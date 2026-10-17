# frozen_string_literal: true

EASY_FIELD = [
  [1, 2, 3, 4],
  [3, 4, 1, 2],
  [2, 1, 4, 3],
  [4, 3, 2, 1]
].freeze

MEDIUM_FIELD = [
  [2, 1, 6, 5, 9, 8, 7, 3, 4],
  [7, 3, 4, 2, 1, 6, 5, 9, 8],
  [5, 9, 8, 7, 3, 4, 2, 1, 6],
  [9, 4, 5, 3, 6, 7, 1, 8, 2],
  [3, 6, 7, 1, 8, 2, 9, 4, 5],
  [1, 8, 2, 9, 4, 5, 3, 6, 7],
  [8, 5, 1, 4, 7, 9, 6, 2, 3],
  [6, 2, 3, 8, 5, 1, 4, 7, 9],
  [4, 7, 9, 6, 2, 3, 8, 5, 1]
].freeze

HARD_FIELD = [
  [7, 16, 14, 12, 13, 10, 11, 1, 5, 6, 15, 8, 2, 3, 4, 9],
  [1, 4, 13, 6, 8, 15, 3, 12, 16, 7, 9, 2, 10, 11, 14, 5],
  [15, 2, 8, 11, 7, 9, 5, 16, 3, 10, 4, 14, 13, 6, 12, 1],
  [3, 5, 10, 9, 6, 14, 2, 4, 1, 12, 13, 11, 15, 8, 7, 16],
  [2, 14, 7, 10, 11, 16, 9, 15, 13, 8, 12, 1, 6, 5, 3, 4],
  [8, 12, 6, 3, 5, 2, 7, 14, 9, 4, 10, 15, 16, 13, 1, 11],
  [11, 9, 1, 4, 12, 13, 10, 6, 7, 3, 16, 5, 8, 14, 15, 2],
  [13, 15, 16, 5, 1, 4, 8, 3, 11, 14, 2, 6, 12, 7, 9, 10],
  [16, 13, 4, 15, 10, 6, 1, 2, 14, 9, 3, 7, 5, 12, 11, 8],
  [14, 3, 5, 1, 9, 12, 4, 11, 6, 15, 8, 16, 7, 10, 2, 13],
  [12, 6, 11, 7, 3, 8, 14, 13, 2, 1, 5, 10, 9, 4, 16, 15],
  [10, 8, 9, 2, 16, 5, 15, 7, 4, 13, 11, 12, 14, 1, 6, 3],
  [6, 10, 2, 13, 4, 11, 12, 5, 15, 16, 7, 3, 1, 9, 8, 14],
  [9, 11, 12, 14, 15, 1, 13, 10, 8, 2, 6, 4, 3, 16, 5, 7],
  [4, 7, 15, 16, 14, 3, 6, 8, 10, 5, 1, 9, 11, 2, 13, 12],
  [5, 1, 3, 8, 2, 7, 16, 9, 12, 11, 14, 13, 4, 15, 10, 6]
].freeze

def run
  game = new_game(initialize_game)
  print_help(game[:board].size)
  print_board(game[:board])
  play(game)
  print_stats(game[:stats])
end

def new_game(board)
  {
    board: board,
    start: board.map(&:dup),
    history: [],
    stats: { moves: 0, errors: 0, hints: 0, undos: 0 }
  }
end

def initialize_game
  print_welcome_message
  difficulty = choose_level
  create_puzzle(initialize_base_field(difficulty))
end

def print_welcome_message
  puts <<~TEXT
    You've launched a console Sudoku game!
    Please, choose a difficulty level:
    1. Easy
    2. Medium
    3. Hard
    After choosing the difficulty level, press Enter to start the game.
  TEXT
end

def read_line
  line = gets
  exit if line.nil?
  line.scrub.strip.downcase
end

def choose_level
  print 'Enter the difficulty level: '
  level = read_line
  until %w[1 2 3].include?(level)
    print 'Rubbish... Please, choose a difficulty level: '
    level = read_line
  end
  level.to_i
end

def initialize_base_field(difficulty)
  case difficulty
  when 1
    EASY_FIELD
  when 2
    MEDIUM_FIELD
  else
    HARD_FIELD
  end
end

def create_puzzle(field)
  field.map do |row|
    row.map { |value| rand(1..10) > 5 ? 0 : value }
  end
end

def print_help(size)
  print_rules(size)
  print_input_help(size)
  print_commands
end

def print_rules(size)
  block = Integer.sqrt(size)
  puts <<~TEXT
    Rules:
    1. Each row must contain the numbers from 1 to #{size} without repeats.
    2. Numbers must not repeat in a column.
    3. Numbers must not repeat in a #{block}x#{block} block.
    4. The starting numbers cannot be changed.
    5. You win when the whole board is filled in correctly.
  TEXT
end

def print_input_help(size)
  puts <<~TEXT
    Input and result:
    1 2 #{size} - puts #{size} into row 1, column 2 (row column number)
    1 2 0 - erases your number in row 1, column 2
    Rows count from the top, columns from the left, from 1. A dot is empty.
    Wrong input or a move against the rules shows an error.
  TEXT
end

def print_commands
  puts <<~TEXT
    h - hint: shows which numbers fit into one empty cell
    u - undoes the last move
    s - shows statistics
    ? - shows the rules again
    q - quits the game
  TEXT
end

def border_line(size, width)
  dashes = '-' * (((width + 1) * size) + 1)
  "+#{([dashes] * size).join('+')}+"
end

def print_board(board)
  size = Integer.sqrt(board.size)
  width = board.size.to_s.length
  border = border_line(size, width)

  puts
  board.each_with_index do |row, index|
    puts border if (index % size).zero?
    puts format_row(row, width)
  end
  puts border, ''
end

def format_row(row, width)
  cells = row.map { |value| (value.zero? ? '.' : value.to_s).rjust(width) }
  blocks = cells.each_slice(Integer.sqrt(row.size)).map { |part| part.join(' ') }
  "| #{blocks.join(' | ')} |"
end

def play(game)
  until solved?(game[:board])
    print 'Your move: '
    input = read_line
    return puts('Sad... Exiting the program') if input == 'q'

    handle_input(game, input)
  end
  puts 'Wow! You made it!'
end

def handle_input(game, input)
  case input
  when '?' then print_help(game[:board].size)
  when 'h' then show_hint(game)
  when 'u' then undo(game)
  when 's' then print_stats(game[:stats])
  else make_move(game, input)
  end
end

def solved?(board)
  board.none? { |row| row.include?(0) }
end

def parse_move(input, size)
  return nil unless input.match?(/\A\d+\s+\d+\s+\d+\z/)

  row, col, number = input.split.map(&:to_i)
  return nil unless row.between?(1, size) && col.between?(1, size) && number <= size

  [row - 1, col - 1, number]
end

def move_error(game, row, col, number)
  return 'Aw, wrong input, type ? for help.' unless row
  return 'You cannot change a starting cell!' unless game[:start][row][col].zero?
  return if allowed?(game[:board], row, col, number)

  "#{number} breaks the rules!"
end

def make_move(game, input)
  row, col, number = parse_move(input, game[:board].size)
  error = move_error(game, row, col, number)
  return report_error(game, error) if error
  return puts('The cell already has this value!') if game[:board][row][col] == number

  change_cell(game, row, col, number)
end

def report_error(game, message)
  game[:stats][:errors] += 1
  puts "Error: #{message}"
end

def change_cell(game, row, col, number)
  game[:history].push([row, col, game[:board][row][col]])
  game[:board][row][col] = number
  game[:stats][:moves] += 1
  print_board(game[:board])
end

def undo(game)
  return puts('Nothing to undo!') if game[:history].empty?

  row, col, previous = game[:history].pop
  game[:board][row][col] = previous
  game[:stats][:undos] += 1
  print_board(game[:board])
end

def empty_cells(board)
  cells = []
  board.each_with_index do |line, row|
    line.each_with_index { |value, col| cells << [row, col] if value.zero? }
  end
  cells
end

def options(board, row, col)
  (1..board.size).select { |number| allowed?(board, row, col, number) }
end

def show_hint(game)
  board = game[:board]
  row, col = empty_cells(board).min_by { |r, c| options(board, r, c).size }
  game[:stats][:hints] += 1
  puts "Hint: row #{row + 1}, column #{col + 1}. #{hint_text(options(board, row, col))}"
end

def hint_text(numbers)
  return 'No number fits here, undo or erase a move.' if numbers.empty?

  "Possible numbers: #{numbers.join(', ')}."
end

def print_stats(stats)
  puts "Moves: #{stats[:moves]}, errors: #{stats[:errors]}, " \
         "hints: #{stats[:hints]}, undos: #{stats[:undos]}"
end

def allowed?(board, row, col, number)
  return true if number.zero? || board[row][col] == number

  !board[row].include?(number) &&
    !board.transpose[col].include?(number) &&
    !block_values(board, row, col).include?(number)
end

def block_values(board, row, col)
  size = Integer.sqrt(board.size)
  top = row / size * size
  left = col / size * size
  board[top, size].map { |line| line[left, size] }.flatten
end

run
