# frozen_string_literal: true

# Represents a single ship on the Battleship grid, tracking its occupied
# coordinates, unique hits received, and sunk status.
# @note Assumes coordinates are `[row, col]` pairs and relies on the caller
#   ({Board#shoot}) to verify that hit cells actually belong to the ship.
# @example
#   ship = Ship.new([[0, 0], [0, 1]])
#   ship.hit([0, 0])
#   ship.sunk? #=> false
class Ship
  def initialize(cells)
    @cells = cells
    @hits = Set.new
  end

  def include?(cell)
    @cells.include?(cell)
  end

  def hit(cell)
    @hits << cell
  end

  def sunk?
    @hits.size == @cells.size
  end
end
