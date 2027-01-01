# frozen_string_literal: true

RSpec.describe 'Member copies their referral link twice in a row' do
  let!(:member) { create(:user, email: 'sam@example.com', password: 'a-long-password') }

  it 'puts the button label back afterwards' do
    visit new_user_session_path
    fill_in 'Email', with: member.email
    fill_in 'Password', with: 'a-long-password'
    click_on 'Sign in'
    expect(page).to have_content('Sign Out')

    visit edit_profile_path
    # Headless browsers may refuse clipboard access, which isn't what's under test
    page.execute_script("Object.defineProperty(navigator, 'clipboard', { value: { writeText: () => Promise.resolve() } })")
    click_on 'Copy referral link'
    click_on 'Copied!'

    # Both reset timers have had time to fire by now
    sleep 2.5
    expect(page).to have_button('Copy referral link')
    capture 'copy button restored'
  end
end
