# frozen_string_literal: true

require_relative 'lib/errors'
require_relative 'lib/input'
require_relative 'lib/stats'
require_relative 'lib/menu'
require_relative 'lib/ship'
require_relative 'lib/board'
require_relative 'lib/game'

begin
  Menu.new(Stats.new).run
rescue Interrupt
  puts 'Bye-Bye!'
end
