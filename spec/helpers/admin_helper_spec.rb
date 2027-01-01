# frozen_string_literal: true

RSpec.describe AdminHelper do
  describe '#reminder_days' do
    it 'lists the days as a phrase' do
      expect(helper.reminder_days([3, 10, 30])).to eq('3, 10 and 30 days')
    end
  end

  describe '#csv_line' do
    it 'stops text being run as a spreadsheet formula' do
      values = ['=1+1', '+1', '-1', '@SUM(A1)', "\t=1", "\r=1"]

      expect(CSV.parse_line(helper.csv_line(values), row_sep: "\n")).to eq(values.map { |value| "'#{value}" })
    end

    it 'leaves other values as they are' do
      expect(helper.csv_line(['Ann-Marie', 'a=b', -5, nil, true])).to eq("Ann-Marie,a=b,-5,,true\n")
    end
  end

  describe '#admin_created_and_updated' do
    let(:created_at) { Time.zone.local(2026, 1, 2, 9, 30) }

    it 'gives just the creation time for a record never updated' do
      price = build(:price, created_at:, updated_at: created_at)

      expect(helper.admin_created_and_updated(price)).to eq(created_at.to_fs(:admin_timestamp))
    end

    it 'adds when it was last updated' do
      price = build(:price, created_at:, updated_at: created_at + 1.day)

      expect(helper.admin_created_and_updated(price))
        .to eq("#{created_at.to_fs(:admin_timestamp)} (updated #{(created_at + 1.day).to_fs(:admin_timestamp)})")
    end
  end

  describe '#stripe_dashboard_link' do
    before do
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with('STRIPE_DASHBOARD_URL').and_return('https://dashboard.stripe.test')
    end

    it 'links the Stripe ID to the record in the dashboard' do
      link = Nokogiri::HTML.fragment(helper.stripe_dashboard_link('customers', 'cus_123')).at_css('a')

      expect([link.text, link['href']]).to eq(['cus_123', 'https://dashboard.stripe.test/customers/cus_123'])
    end
  end

  describe '#admin_new_button' do
    it 'links to the new form as a primary button' do
      html = Nokogiri::HTML.fragment(helper.admin_new_button(Post))
      link = html.at_css('a')

      expect(link.text).to eq('New Post')
      expect(link['href']).to eq(new_admin_post_path)
      expect(link['class']).to eq('btn btn-primary')
    end

    it 'supports a custom label and query params' do
      project = create(:project)
      html = helper.admin_new_button(Plot, label: 'Create New Plot', params: { project_id: project.hashid })
      link = Nokogiri::HTML.fragment(html).at_css('a')

      expect([link.text, link['href']]).to eq(['Create New Plot', new_admin_plot_path(project_id: project.hashid)])
    end

    it 'supports a small size' do
      link = Nokogiri::HTML.fragment(helper.admin_new_button(Post, small: true)).at_css('a')

      expect(link['class']).to eq('btn btn-primary btn-sm')
    end
  end

  describe '#admin_edit_button' do
    it 'links to the edit form as a secondary button' do
      post = create(:post)
      link = Nokogiri::HTML.fragment(helper.admin_edit_button(post)).at_css('a')

      expect(link.text).to eq('Edit Post')
      expect(link['href']).to eq(edit_admin_post_path(post))
      expect(link['class']).to eq('btn btn-secondary')
    end

    it 'supports a small size' do
      promo_code = create(:promo_code)
      link = Nokogiri::HTML.fragment(helper.admin_edit_button(promo_code, small: true)).at_css('a')

      expect(link.text).to eq('Edit Promo Code')
      expect(link['class']).to eq('btn btn-secondary btn-sm')
    end
  end

  describe '#admin_page_header' do
    it 'renders the title with the given actions alongside' do
      html = Nokogiri::HTML.fragment(
        helper.admin_page_header('Posts') { helper.admin_new_button(Post) }
      )

      expect(html.at_css('h1').text).to eq('Posts')
      expect(html.at_css('div > div a').text).to eq('New Post')
    end
  end
end
