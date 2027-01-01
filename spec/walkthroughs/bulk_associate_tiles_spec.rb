# frozen_string_literal: true

RSpec.describe 'Admin bulk associates a post to tiles' do
  let!(:admin) { create(:user, admin: true, email: 'olive@example.com', password: 'a-long-password') }
  let(:tile) { create(:tile, plot: create(:plot), w3w: 'apple.mango.plum', southwest: 'POINT(-0.02010 51.51570)', northeast: 'POINT(-0.02006 51.51573)') }

  # Fires beforeunload as a page exit would, without actually leaving, and says whether it asked to stop
  def asks_before_leaving?
    page.evaluate_script(<<~JS)
      (() => {
        const event = new Event('beforeunload', { cancelable: true });
        window.dispatchEvent(event);
        return event.defaultPrevented;
      })()
    JS
  end

  def log_in_as_admin
    visit new_user_session_path
    fill_in 'Email', with: admin.email
    fill_in 'Password', with: 'a-long-password'
    click_on 'Sign in'
    expect(page).to have_content('Sign Out')
  end

  before do
    log_in_as_admin
    visit bulk_association_edit_admin_post_path(create(:post), plot: tile.plot.hashid)
  end

  it 'asks before leaving only once a tile has been toggled' do
    expect(page).to have_css('#map .leaflet-interactive')
    expect(asks_before_leaving?).to be false

    page.execute_script("tiles.eachLayer((layer) => layer.fire('click'))")

    expect(page).to have_field('w3w_list', with: tile.w3w, readonly: true)
    expect(asks_before_leaving?).to be true
  end
end
