# frozen_string_literal: true

# Represents a 10x10 Battleship game grid managing fleet placement, shot tracking,
# and ASCII rendering. Coordinates are handled internally as zero-based [row, col] pairs.
# @note Depends on external {Ship} class and {InvalidShotError} exception.
# @example
#   board = Board.new
#   board.shoot(Board.parse('B5')) #=> :hit, :miss, or :sunk
class Board
  SIZE = 10
  LETTERS = %w[A B C D E F G H I J].freeze
  FLEET = [4, 3, 3, 2, 2, 2, 1, 1, 1, 1].freeze

  def self.parse(text)
    match = /\A([a-j])(10|[1-9])\z/i.match(text)
    raise InvalidShotError, 'Enter a letter A-J and a number 1-10, for example B5!' unless match

    [match[2].to_i - 1, LETTERS.index(match[1].upcase)]
  end

  def self.cell_name(cell)
    "#{LETTERS[cell.last]}#{cell.first + 1}"
  end

  def initialize
    @ships = []
    @shots = {}
    place_ships
  end

  def shoot(cell)
    raise InvalidShotError, 'You have already shot at this cell!' if @shots.key?(cell)

    ship = ship_at(cell)
    @shots[cell] = ship ? :hit : :miss
    return :miss unless ship

    ship.hit(cell)
    ship.sunk? ? :sunk : :hit
  end

  def all_sunk?
    @ships.all?(&:sunk?)
  end

  def ships_left
    @ships.count { |ship| !ship.sunk? }
  end

  def draw(show_ships)
    lines = ["   #{LETTERS.join(' ')}"]
    SIZE.times do |row|
      symbols = (0...SIZE).map { |col| symbol([row, col], show_ships) }
      lines << "#{(row + 1).to_s.rjust(2)} #{symbols.join(' ')}"
    end
    lines.join("\n")
  end

  private

  def symbol(cell, show_ships)
    case @shots[cell]
    when :hit then 'X'
    when :miss then 'o'
    else show_ships && ship_at(cell) ? '#' : '.'
    end
  end

  def ship_at(cell)
    @ships.find { |ship| ship.include?(cell) }
  end

  def place_ships
    FLEET.each do |size|
      cells = random_cells(size)
      cells = random_cells(size) until free?(cells)
      @ships << Ship.new(cells)
    end
  end

  def random_cells(size)
    row = rand(SIZE)
    col = rand(SIZE)
    horizontal = [true, false].sample
    (0...size).map { |i| horizontal ? [row, col + i] : [row + i, col] }
  end

  def free?(cells)
    cells.all? { |row, col| row < SIZE && col < SIZE && no_ships_around?(row, col) }
  end

  def no_ships_around?(row, col)
    around = ((row - 1)..(row + 1)).to_a.product(((col - 1)..(col + 1)).to_a)
    around.none? { |cell| ship_at(cell) }
  end
end
