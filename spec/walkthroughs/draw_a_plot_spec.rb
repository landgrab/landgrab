# frozen_string_literal: true

RSpec.describe 'Admin draws a plot on the map' do
  let!(:admin) { create(:user, admin: true, email: 'olive@example.com', password: 'a-long-password') }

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
    visit new_admin_plot_path
  end

  it 'asks before leaving once a polygon has been drawn' do
    expect(page).to have_css('.leaflet-draw-draw-polygon')
    page.execute_script(<<~JS)
      map.fire(L.Draw.Event.CREATED, {
        layerType: 'polygon',
        layer: L.polygon([[51.51576, -0.02018], [51.51591, -0.02002], [51.51558, -0.01981]])
      });
    JS

    expect(page).to have_field('plot_polygon', with: /\APOLYGON/)
    expect(asks_before_leaving?).to be true
  end
end
