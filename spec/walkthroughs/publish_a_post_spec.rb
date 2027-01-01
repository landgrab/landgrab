# frozen_string_literal: true

RSpec.describe 'Admin publishes a post about a tile' do
  let!(:project) { create(:project, title: 'Hedgerow Revival', public: true) }
  let!(:plot) { create(:plot, project:, title: 'Meadow Edge') }
  let!(:tile) { create(:tile, plot:, w3w: 'apple.mango.plum') }
  let!(:admin) { create(:user, admin: true, first_name: 'Olive', email: 'olive@example.com', password: 'a-long-password') }

  it 'publishes a post that mentions a tile, so it is associated with and shown on that tile' do
    visit new_user_session_path
    fill_in 'Email', with: admin.email
    fill_in 'Password', with: 'a-long-password'
    click_on 'Sign in'
    expect(page).to have_content('Sign Out')

    visit admin_posts_path
    capture 'admin posts'

    click_on 'New Post'
    # The rich text editors load from a CDN and replace the form's text boxes once ready, so wait for them before
    # typing anything, or the editors' setup can interrupt the typing and move it into another field.
    body_field = find('label', text: 'Body', exact_text: true).ancestor('.row')
    body_editor = body_field.find('.toastui-editor-md-container .ProseMirror')

    fill_in 'Title', with: 'First hedgerow planted'
    body_editor.send_keys('We planted the first hedgerow beside ///apple.mango.plum this morning - thank you for supporting it!')
    capture 'write the post'

    click_on 'Create Post'
    expect(page).to have_content('Post was successfully created.')
    capture 'post created'

    visit tile_path(tile)
    expect(page).to have_content('First hedgerow planted')
    capture 'post shown on the tile', full: true
  end
end
