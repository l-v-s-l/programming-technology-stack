# frozen_string_literal: true

# Runs the main CLI navigation loop for Battleship, allowing players to start
# matches, view game rules, or exit while tracking session statistics.
# @note Requires {Input} module, {Game}, and a `stats` object responding to
#   `#add_win`, `#add_loss`, and `#summary` (duck-typed).
# @example
#   Menu.new(Stats.new).run
class Menu
  include Input

  MENU = <<~TEXT
    === BATTLESHIP ===
    1. New game
    2. Rules
    3. Exit
  TEXT

  RULES = <<~TEXT
    Rules:
    1. The board is 10x10: columns A-J, rows 1-10. A shot looks like B5
    2. Each player has 10 ships: one of 4 cells, two of 3, three of 2 and four of 1
    3. Ships are placed automatically and never touch each other, even diagonally
    4. Players shoot in turns. The first one to sink all enemy ships wins
    5. Symbols: # ship, X hit, o miss, . unknown
    6. Type q instead of a shot to leave the game
  TEXT

  def initialize(stats)
    @stats = stats
  end

  def run
    loop do
      puts MENU
      print 'Your choice: '
      choice = read_line
      break if choice == '3'

      handle_choice(choice)
    end
    puts "Bye!\n#{@stats.summary}"
  end

  private

  def handle_choice(choice)
    case choice
    when '1' then play
    when '2' then puts RULES
    else puts 'Rubbish... Please, choose 1, 2 or 3'
    end
  end

  def play
    case Game.new.play
    when :win then @stats.add_win
    when :loss then @stats.add_loss
    else puts 'The game was left, so it is not counted'
    end
    puts @stats.summary
  end
end
