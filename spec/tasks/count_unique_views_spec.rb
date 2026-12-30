# frozen_string_literal: true

require 'rails_helper'
require 'rake'

RSpec.describe 'post:count_unique_views' do # rubocop:disable RSpec/DescribeClass
  before do
    Rails.application.load_tasks unless Rake::Task.task_defined?('post:count_unique_views')
    Rake::Task['post:count_unique_views'].reenable
  end

  it 'writes CSV which keeps commas and quotes in titles' do
    create(:post, title: 'Oak, "ash" and elm')

    expect { Rake::Task['post:count_unique_views'].invoke }.to output(/,"Oak, ""ash"" and elm",0$/).to_stdout
  end
end
