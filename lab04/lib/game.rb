# frozen_string_literal: true

# Orchestrates a console Battleship match between a human player and a heuristic AI.
# Manages the turn loop, CLI rendering, user input handling, and target-hunting logic
# until one fleet is destroyed or the player quits.
# @note Requires {Input} module (for `#read_line`), {Board}, and {InvalidShotError}.
# @example
#   Game.new.play #=> :win, :loss, or :quit
class Game
  include Input

  MESSAGES = { miss: 'Miss!', hit: 'Hit!', sunk: 'Ship sunk!' }.freeze

  def initialize
    @player_board = Board.new
    @computer_board = Board.new
    @computer_moves = (0...Board::SIZE).to_a.product((0...Board::SIZE).to_a).shuffle
    @wounded = []
  end

  def play
    loop do
      show_boards(false)
      return :quit if player_turn == :quit
      return finish(:win) if @computer_board.all_sunk?

      computer_turn
      return finish(:loss) if @player_board.all_sunk?
    end
  end

  private

  def player_turn
    loop do
      print 'Your shot (for example B5, q - quit): '
      input = read_line
      return :quit if input == 'q'

      result = @computer_board.shoot(Board.parse(input))
      return puts("You shoot at #{input.upcase}: #{MESSAGES[result]}")
    rescue InvalidShotError => e
      puts "Error: #{e.message}"
    end
  end

  def computer_turn
    near = @wounded.flat_map { |r, c| [[r - 1, c], [r + 1, c], [r, c - 1], [r, c + 1]] }
    cell = (near & @computer_moves).first || @computer_moves.last
    @computer_moves.delete(cell)
    result = @player_board.shoot(cell)
    remember(cell, result)
    puts "Computer shoots at #{Board.cell_name(cell)}: #{MESSAGES[result]}"
  end

  def remember(cell, result)
    @wounded << cell unless result == :miss
    return unless result == :sunk

    @wounded.each { |r, c| @computer_moves -= [r - 1, r, r + 1].product([c - 1, c, c + 1]) }
    @wounded.clear
  end

  def show_boards(reveal)
    puts "Your board (ships left: #{@player_board.ships_left}):", @player_board.draw(true)
    puts "Computer board (ships left: #{@computer_board.ships_left}):", @computer_board.draw(reveal)
    puts
  end

  def finish(result)
    show_boards(true)
    puts result == :win ? 'Wow! You won!' : 'Sad... The computer won...'
    result
  end
end
