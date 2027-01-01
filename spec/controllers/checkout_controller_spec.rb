# frozen_string_literal: true

RSpec.describe CheckoutController do
  render_views

  let(:user) { create(:user, stripe_customer_id: "cus_#{rand(999_999)}") }
  let(:project) { create(:project) }

  before do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('STRIPE_PUBLISHABLE_KEY').and_return('pk_test_123456')
  end

  describe 'GET checkout#generate' do
    let(:price) { create(:price) }

    it 'redirects to the checkout page' do
      get :generate, params: { price: price.hashid }

      expect(response).to redirect_to(checkout_checkout_url(price: price.hashid))
    end
  end

  describe 'GET checkout#checkout' do
    let(:promo_code) { create(:promo_code) }
    let(:price) { create(:price) }

    before do
      sign_in(user)

      stub_stripe_api(:post, 200, 'checkout/sessions', 'checkout_sessions/new')

      allow(Stripe::Checkout::Session).to receive(:create).and_call_original
    end

    context 'when user is signed out' do
      before do
        sign_out(user)
      end

      it 'redirects to registration page' do
        get :checkout, params: { price: price.hashid }

        expect(response).to redirect_to(new_user_registration_path)
        expect(flash[:notice]).to include('Please register')
      end
    end

    context 'when user is not stripe enrolled' do
      before do
        user.update!(stripe_customer_id: nil)

        stub_stripe_api(:get, 200, 'customers/search', 'customers/search/empty', "query=email:'#{user.email}'")
        stub_stripe_api(:post, 200, 'customers', 'customers/create')
      end

      it 'enrols customer with Stripe' do
        get :checkout, params: { price: price.hashid }

        expect(user.reload.stripe_customer_id).to eq 'cus_aoeuidhtns'
      end
    end

    context 'when a free trial checkout is refused' do
      let(:promo_code) { create(:promo_code, :free_trial) }
      let(:taken_tile) { create(:tile, plot: create(:plot, project: price.project)) }

      before { create(:subscription, tile: taken_tile, project: price.project) }

      it 'drops the trial heading and offers a way forward' do
        get :checkout, params: { price: price.hashid, tile: taken_tile.hashid, code: promo_code.code }

        expect(response.body).not_to include('Start your free trial')
        expect(response.body).to include(find_tile_project_path(price.project), subscriptions_path)
      end
    end

    context 'with a tile which someone else has taken' do
      it 'refuses to start a checkout' do
        taken_tile = create(:tile, plot: create(:plot, project: price.project))
        create(:subscription, tile: taken_tile, project: price.project)

        get :checkout, params: { price: price.hashid, tile: taken_tile.hashid }

        expect(response.body).to include('that tile has already been taken')
        expect(Stripe::Checkout::Session).not_to have_received(:create)
      end
    end

    context 'with a tile whose subscription was cancelled' do
      let(:tile) { create(:tile, plot: create(:plot, project: price.project)) }

      before { create(:subscription, tile:, project: price.project, stripe_status: :canceled) }

      it 'allows subscribing to it again' do
        get :checkout, params: { price: price.hashid, tile: tile.hashid }

        expect(Stripe::Checkout::Session).to have_received(:create)
      end
    end

    it 'returns success response with stripe javascript' do
      get :checkout, params: { price: price.hashid }

      expect(response).to be_successful
      expect(response.body).to include('js.stripe.com')
    end

    it 'creates a checkout session with price specified' do
      get :checkout, params: { price: price.hashid }

      expect(Stripe::Checkout::Session).to have_received(:create).with(hash_including(line_items: [{ price: price.stripe_id, quantity: 1 }]))
    end

    it 'creates a checkout session with supplied promo code specified' do
      get :checkout, params: { price: price.hashid, code: promo_code.code }

      expect(Stripe::Checkout::Session).to have_received(:create).with(hash_including(discounts: [{ promotion_code: promo_code.stripe_id }]))
    end

    context 'with a free trial promo code' do
      let(:promo_code) { create(:promo_code, :free_trial, code: 'FREETRIAL') }

      it 'starts a trial that pauses if no payment method is added' do
        get :checkout, params: { price: price.hashid, code: promo_code.code }

        expect(Stripe::Checkout::Session).to have_received(:create).with(
          hash_including(subscription_data: hash_including(trial_period_days: 14, trial_settings: { end_behavior: { missing_payment_method: 'pause' } }))
        )
      end

      it 'does not require a payment method' do
        get :checkout, params: { price: price.hashid, code: promo_code.code }

        expect(Stripe::Checkout::Session).to have_received(:create).with(hash_including(payment_method_collection: 'if_required'))
      end

      it 'does not apply a Stripe discount' do
        get :checkout, params: { price: price.hashid, code: promo_code.code }

        expect(Stripe::Checkout::Session).to have_received(:create).with(hash_not_including(:discounts))
      end

      it 'headlines the page as a free trial needing no card' do
        get :checkout, params: { price: price.hashid, code: promo_code.code }

        expect(response.body).to include('Start your free trial – no card needed')
      end
    end

    shared_context 'with a trial referral link' do
      let(:promo_code) { create(:promo_code, :free_trial, code: 'FREETRIAL') }
      let(:referrer) { create(:user, first_name: 'Janine') }
      let(:referrer_token) { referrer.referral_token }

      def follow_link
        get :checkout, params: { price: price.hashid, code: promo_code.code, referrer: referrer_token }
      end
    end

    context 'with a trial referral link' do
      include_context 'with a trial referral link'

      it 'headlines the page as a free trial from the referrer' do
        follow_link

        expect(response.body).to include('Your free trial from Janine – no card needed')
      end

      it 'records the referrer on the subscription metadata' do
        follow_link

        expect(Stripe::Checkout::Session).to have_received(:create).with(
          hash_including(subscription_data: hash_including(metadata: hash_including(trial_referrer: referrer.hashid)))
        )
      end

      it 'refers the user to them' do
        expect { follow_link }.to change { user.reload.referrer }.from(nil).to(referrer)
      end

      it 'keeps a referrer the user already has' do
        other = create(:user)
        user.update!(referrer: other)

        follow_link

        expect(user.reload.referrer).to eq other
      end
    end

    context 'with a trial referral link from the user themselves' do
      include_context 'with a trial referral link'

      let(:referrer_token) { user.referral_token }

      it 'warns and offers the trial without a referrer' do
        follow_link

        expect(flash.now[:warning]).to include("can't be referred by yourself")
        expect(response.body).to include('Start your free trial – no card needed')
        expect(user.reload.referrer).to be_nil
      end
    end

    context 'with a trial referral link from an unknown referrer' do
      include_context 'with a trial referral link'

      let(:referrer_token) { 'doesnotexist' }

      it 'warns but still starts the trial' do
        follow_link

        expect(flash.now[:warning]).to include("couldn't tell who sent this link")
        expect(Stripe::Checkout::Session).to have_received(:create).with(hash_including(subscription_data: hash_including(trial_period_days: 14)))
      end
    end

    context 'with a trial referral link whose code is not a free trial' do
      include_context 'with a trial referral link'

      let(:promo_code) { create(:promo_code) }

      it 'warns, refers the user and applies the code as usual' do
        follow_link

        expect(flash.now[:warning]).to include("doesn't include a free trial")
        expect(user.reload.referrer).to eq referrer
        expect(Stripe::Checkout::Session).to have_received(:create).with(hash_including(discounts: [{ promotion_code: promo_code.stripe_id }]))
      end
    end

    context 'with a trial referral link when the user has already had a free trial' do
      include_context 'with a trial referral link'

      before { create(:subscription, subscriber: user, trial_started_at: 1.year.ago) }

      it 'warns and checks out at the full price' do
        follow_link

        expect(flash.now[:warning]).to include('already used a free trial')
        expect(Stripe::Checkout::Session).to have_received(:create).with(hash_including(subscription_data: { metadata: anything }))
        expect(response.body).to include('<h1>Checkout</h1>')
      end

      it 'still refers them' do
        expect { follow_link }.to change { user.reload.referrer }.to(referrer)
      end
    end

    it 'explains when the promo code has expired' do
      allow(Stripe::Checkout::Session).to receive(:create).and_raise(Stripe::InvalidRequestError.new('Coupon expired: SAVE10', 'coupon'))

      get :checkout, params: { price: price.hashid, code: promo_code.code }

      expect(response).to be_successful
      expect(response.body).to include('this promo code has expired')
    end

    it 'explains when the customer has already used the promo code' do
      allow(Stripe::Checkout::Session).to receive(:create)
        .and_raise(Stripe::InvalidRequestError.new('This promotion code cannot be redeemed because the associated customer has prior transactions.', 'promotion_code'))

      get :checkout, params: { price: price.hashid, code: promo_code.code }

      expect(response.body).to include('already used this promo code')
    end

    it 'warns about an unknown promo code and carries on' do
      get :checkout, params: { price: price.hashid, code: 'NOPE' }

      expect(response).to be_successful
      expect(flash.now[:warning]).to include("couldn't find the code 'NOPE'")
    end

    it 'stops a second free trial from any free-trial code' do
      create(:subscription, subscriber: user, trial_started_at: 1.year.ago)

      get :checkout, params: { price: price.hashid, code: create(:promo_code, :free_trial, code: 'FREETRIAL').code }

      expect(flash.now[:warning]).to include('already used a free trial')
      expect(Stripe::Checkout::Session).to have_received(:create).with(hash_including(allow_promotion_codes: true))
    end

    it 'headlines the page as a checkout for ordinary promo codes' do
      get :checkout, params: { price: price.hashid, code: promo_code.code }

      expect(response.body).to include('<h1>Checkout</h1>')
      expect(response.body).not_to include('no card needed')
    end

    it 'does not start a trial for ordinary promo codes' do
      get :checkout, params: { price: price.hashid, code: promo_code.code }

      expect(Stripe::Checkout::Session).to have_received(:create).with(
        hash_including(subscription_data: { metadata: anything })
      )
    end

    it 'creates a checkout session with tile subscription metadata' do
      tile = create(:tile)

      get :checkout, params: { price: price.hashid, tile: tile.hashid }

      expect(Stripe::Checkout::Session).to have_received(:create).with(hash_including(subscription_data: { metadata: hash_including(tile: tile.hashid) }))
    end

    describe 'project scope' do
      let(:other_project_tile) { create(:tile, plot: create(:plot)) }

      it "records the price's project, not some default project" do
        create(:project) # an earlier project that must not be picked up by default

        get :checkout, params: { price: price.hashid }

        expect(Stripe::Checkout::Session).to have_received(:create).with(
          hash_including(subscription_data: { metadata: hash_including(project: price.project.hashid) })
        )
      end

      it 'accepts a tile in the same project as the price' do
        tile = create(:tile, plot: create(:plot, project: price.project))

        get :checkout, params: { price: price.hashid, tile: tile.hashid }

        expect(Stripe::Checkout::Session).to have_received(:create)
      end

      it 'refuses a tile in a different project to the price' do
        get :checkout, params: { price: price.hashid, tile: other_project_tile.hashid }

        expect(response.body).to include('belong to different projects')
      end

      it 'does not create a checkout session for mismatched projects' do
        get :checkout, params: { price: price.hashid, tile: other_project_tile.hashid }

        expect(Stripe::Checkout::Session).not_to have_received(:create)
      end

      it 'refuses an explicit project that is not the price\'s project' do
        get :checkout, params: { price: price.hashid, project: create(:project).slug }

        expect(response.body).to include('belong to different projects')
      end

      it 'works out the project from the tile when no price was chosen' do
        get :checkout, params: { tile: other_project_tile.hashid }

        expect(response.body).to include('You did not select a price')
      end

      it 'records where the user came from when no price was chosen' do
        allow(Sentry).to receive(:capture_message)
        request.headers['Referer'] = 'https://example.com/some-page'

        get :checkout, params: { tile: other_project_tile.hashid }

        expect(Sentry).to have_received(:capture_message)
          .with(/did not select a price/, extra: hash_including(referrer: 'https://example.com/some-page'))
      end

      it 'works out the project from an explicit project when no price was chosen' do
        get :checkout, params: { project: project.slug }

        expect(response.body).to include('You did not select a price')
      end

      it 'sends the user to choose a project when there is nothing to derive one from' do
        get :checkout

        expect(response).to redirect_to(projects_path)
      end

      it 'scopes the page to the project' do
        get :checkout, params: { price: price.hashid }

        expect(response.parsed_body.css('nav a.navbar-brand').map { |a| a.text.squish }).to include(price.project.title)
      end
    end

    it 'creates a checkout session with redemption_mode subscription metadata' do
      get :checkout, params: { price: price.hashid, redemption_mode: 'self' }

      expect(Stripe::Checkout::Session).to have_received(:create).with(hash_including(subscription_data: { metadata: hash_including(redemption_mode: 'self') }))
    end
  end
end
