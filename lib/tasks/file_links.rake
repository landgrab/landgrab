# frozen_string_literal: true

namespace :images do
  desc 'Make links to uploaded files in saved text relative (lists them only, unless APPLY=1)'
  task relativise_links: :environment do
    apply = ENV['APPLY'] == '1'
    changes = RelativeFileLinksService.call(apply:)

    changes.each do |change|
      puts change.label
      change.links.each { |link| puts "  #{link}" }
    end

    count = changes.sum { |change| change.links.size }
    puts apply ? "Made #{count} link(s) relative." : "Would make #{count} link(s) relative. Run with APPLY=1 to do so."
  end
end
