# frozen_string_literal: true

RSpec.describe ApplicationHelper do
  describe '#login_provider_authorize_path' do
    it 'returns the Google authorize path' do
      expect(helper.login_provider_authorize_path('google_oauth2')).to eq('/users/auth/google_oauth2')
    end

    it 'returns the LinkedIn authorize path' do
      expect(helper.login_provider_authorize_path('linkedin')).to eq('/users/auth/linkedin')
    end

    it 'returns nil for an unknown provider' do
      expect(helper.login_provider_authorize_path('myspace')).to be_nil
    end
  end

  describe '#navbar_links' do
    subject(:links) { helper.navbar_links(project:, user:) }

    let(:user) { nil }
    let(:project) { nil }

    # The seeded project (from db:setup) must not count towards the projects each example creates
    before { Project.find_each { |seeded| seeded.update!(public: false) } }

    def link_texts
      links.map(&:first)
    end

    context 'with several public projects' do
      before { create_list(:project, 2) }

      it 'offers the chooser, not Explore, outside a project' do
        expect(link_texts).to eq(%w[Projects About])
      end
    end

    context 'with several public projects, inside one' do
      let(:project) { create(:project) }

      before { create(:project) }

      it 'offers its Explore and a deliberate Switch project link' do
        expect(links).to eq([['Explore', explore_project_path(project)],
                             ['Switch project', projects_path],
                             ['About', about_path]])
      end
    end

    context 'with a single public project' do
      let!(:only_project) { create(:project) }

      it 'explores that project and never offers switching' do
        expect(links).to eq([['Explore', explore_project_path(only_project)], ['About', about_path]])
      end

      it 'ignores private projects when counting' do
        create(:project, public: false)

        expect(link_texts).to eq(%w[Explore About])
      end
    end

    context 'with no public projects' do
      it 'only offers About' do
        expect(link_texts).to eq(%w[About])
      end
    end

    context 'when signed in' do
      let(:user) { create(:user, username: 'sam') }

      before { create(:project) }

      it 'adds the profile and subscriptions, but no My Tile' do
        expect(link_texts).to eq(['Explore', 'My Profile', 'Subscriptions', 'About'])
      end

      it 'links to the profile by username' do
        expect(links.assoc('My Profile').last).to eq(user_profile_path('sam'))
      end
    end
  end
end
