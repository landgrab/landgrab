# frozen_string_literal: true

require 'rails_helper'
require 'rake'

RSpec.describe 'validate:internal_links' do # rubocop:disable RSpec/DescribeClass
  def run_task
    Rails.application.load_tasks unless Rake::Task.task_defined?('validate:internal_links')
    Rake::Task['validate:internal_links'].reenable
    Rake::Task['validate:internal_links'].invoke
  end

  let!(:plot) { create(:plot) }

  it 'reports nothing when every link works' do
    plot.update_columns(description: '[home](/about)') # rubocop:disable Rails/SkipsModelValidations

    expect { run_task }.to output(/0 problem link/).to_stdout
  end

  it 'reports links already saved before the check existed, and exits non-zero' do
    plot.update_columns(description: '[gone](/posts/NOPE99) [admin](/admin/plots/1)') # rubocop:disable Rails/SkipsModelValidations

    expect { run_task }.to raise_error(SystemExit) { |error| expect(error.status).to eq(1) }
                       .and output(%r{Plot##{plot.hashid} description contains a broken link \(/posts/NOPE99\).*admin page.*2 problem link}m).to_stdout
  end
end
