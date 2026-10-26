# frozen_string_literal: true

# Tracks in-memory win and loss counters across a Battleship session and
# formats a human-readable score summary.
# @see Menu
# @example
#   stats = Stats.new
#   stats.add_win
#   stats.summary #=> "Game stat: 1 win(s), 0 loss(es)."
class Stats
  def initialize
    @wins = 0
    @losses = 0
  end

  def add_win
    @wins += 1
  end

  def add_loss
    @losses += 1
  end

  def summary
    "Game stat: #{@wins} win(s), #{@losses} loss(es)."
  end
end
