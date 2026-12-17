# frozen_string_literal: true

RSpec.describe Admin::ProjectsController do
  render_views

  before { sign_in(create(:user, admin: true), scope: :user) }

  describe 'GET new' do
    it_behaves_like 'a new form with Markdown editors', {
      'project_description' => 'full',
      'project_welcome_text' => 'full',
      'project_subscriber_benefits' => 'full',
      'project_subscription_confirmation_body' => 'email',
      'project_tile_reminder_body' => 'email',
      'project_redemption_reminder_body' => 'email'
    }
  end

  describe 'GET new email copy framing' do
    let(:page) { response.parsed_body }

    before { get :new }

    def message_field(textarea_id)
      page.at_css("##{textarea_id}").ancestors('.col-sm-10').first.text.squish
    end

    # What the form shows before and after a message editor, found by where it sits around the textarea
    def text_before(textarea_id)
      page.at_css("##{textarea_id}").at_xpath('preceding-sibling::div[1]').text.squish
    end

    def text_after(textarea_id)
      page.at_css("##{textarea_id}").at_xpath('following-sibling::div[1]').text.squish
    end

    it 'puts the greeting before and the button after the tile reminder message' do
      expect([text_before('project_tile_reminder_body'), text_after('project_tile_reminder_body')])
        .to match([/Hey \[name\],/, /Choose your tile.*organisation name/])
    end

    it 'puts the greeting before and the button after the redemption reminder message' do
      expect([text_before('project_redemption_reminder_body'), text_after('project_redemption_reminder_body')])
        .to match([/Hey \[name\],/, /Redeem or gift your subscription.*organisation name/])
    end

    describe 'confirmation email' do
      let(:field) { message_field('project_subscription_confirmation_body') }

      it 'puts the greeting before the intro and the variants after it' do
        expect([text_before('project_subscription_confirmation_body'), text_after('project_subscription_confirmation_body')])
          .to match([/Hey \[name\],/, /free trial.*View your subscription/])
      end

      it 'shows the free trial line with when it appears' do
        expect(field).to include('if the subscription is a free trial Your subscription is currently a free trial.')
      end

      it 'shows the tile line with when it appears' do
        expect(field).to include('if a tile has been chosen Your subscription is linked to [tile address]: view this tile.')
      end

      it 'shows the redeem nudge with when it appears' do
        expect(field).to include('if the subscription has no redeemer yet The next step is to redeem')
      end

      it 'shows the choose a tile nudge with when it appears' do
        expect(field).to include('if the subscriber redeemed it but has not chosen a tile The next step is to choose your tile. Find a tile')
      end

      it 'shows the redeemer nudge with when it appears' do
        expect(field).to include('if someone else redeemed it and has not chosen a tile The next step is for [redeemer name] to choose a tile.')
      end

      it 'always ends with the button to view the subscription' do
        expect(field).to include('always View your subscription')
      end
    end
  end
end
