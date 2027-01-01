# frozen_string_literal: true

RSpec.describe 'Admin uses the default text for a project email' do
  let!(:admin) { create(:user, admin: true, email: 'olive@example.com', password: 'a-long-password') }
  let!(:project) { create(:project) }

  def asks_before_leaving?
    page.evaluate_script(<<~JS)
      (() => {
        const event = new Event('beforeunload', { cancelable: true });
        window.dispatchEvent(event);
        return event.defaultPrevented;
      })()
    JS
  end

  it 'counts the form as unsaved' do
    visit new_user_session_path
    fill_in 'Email', with: admin.email
    fill_in 'Password', with: 'a-long-password'
    click_on 'Sign in'
    expect(page).to have_content('Sign Out')
    visit edit_admin_project_path(project)

    # A subject field has no rich text editor to report the change for it
    find('[data-use-default$="_subject"]', match: :first, visible: :all).execute_script('this.click()')

    expect(asks_before_leaving?).to be true
  end
end
