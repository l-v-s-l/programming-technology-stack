# frozen_string_literal: true

# Raised when a player action violates shot validation rules, such as malformed
# coordinate input or targeting an already fired-upon cell.
# @see Board.parse
# @see Board#shoot
class InvalidShotError < StandardError
end
