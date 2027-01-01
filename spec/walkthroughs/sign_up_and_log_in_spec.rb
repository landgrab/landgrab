# frozen_string_literal: true

RSpec.describe 'Sign up and sign in' do
  let!(:project) { create(:project, title: 'Hedgerow Revival', public: true) }

  it 'registers a new account, signs out and signs back in' do
    visit new_user_registration_path
    expect(page).to have_button('Register')
    capture 'registration form'

    fill_in 'First name', with: 'Freya'
    fill_in 'Last name', with: 'Stark'
    fill_in 'Email', with: 'freya@example.com'
    fill_in 'Password', with: 'a-long-password', match: :prefer_exact
    fill_in 'Confirm password', with: 'a-long-password'
    capture 'registration form filled in'
    click_on 'Register'

    expect(page).to have_content('Sign Out')
    capture 'welcome'

    click_on 'Sign Out'
    click_on 'Sign In'
    expect(page).to have_button('Sign in')
    capture 'sign in form'

    fill_in 'Email', with: 'freya@example.com'
    fill_in 'Password', with: 'a-long-password'
    click_on 'Sign in'

    expect(page).to have_content('Sign Out')
    capture 'signed in'
  end
end
