# frozen_string_literal: true

RSpec.describe 'Admin leaves a post form with unsaved changes' do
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

  def wait_for_editors
    find('label', text: 'Body', exact_text: true).ancestor('.row').find('.toastui-editor-md-container .ProseMirror')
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
    visit new_admin_post_path
  end

  it 'does not ask when nothing has been changed' do
    wait_for_editors
    expect(asks_before_leaving?).to be false
  end

  it 'asks after typing in a field' do
    wait_for_editors
    fill_in 'Title', with: 'Draft'
    expect(asks_before_leaving?).to be true
  end

  it 'asks after typing in the body editor' do
    wait_for_editors.send_keys('Some words')
    expect(asks_before_leaving?).to be true
  end

  it 'does not ask when the changes are being saved' do
    body_editor = wait_for_editors
    fill_in 'Title', with: 'Saved post'
    body_editor.send_keys('Some words')
    click_on 'Create Post'
    expect(page).to have_content('Post was successfully created.')
  end
end
