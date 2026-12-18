# frozen_string_literal: true

namespace :help do
  desc 'Check that the labels the help guide quotes still appear in the app'
  task check_labels: :environment do
    offenses = HelpLabelCheck.default.offenses
    puts offenses
    abort("#{offenses.size} help guide labels not found") if offenses.any?
    puts 'Help guide labels OK'
  end
end
