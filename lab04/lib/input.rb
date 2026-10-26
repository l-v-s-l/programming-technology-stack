# frozen_string_literal: true

# Provides sanitized CLI input reading from standard input (`$stdin`).
# Trims whitespace, replaces invalid byte sequences, normalizes text to lowercase,
# and raises {Interrupt} on EOF (e.g., Ctrl+D / Ctrl+Z).
# @example
#   include Input
#   read_line #=> "b5"
module Input
  def read_line
    line = $stdin.gets
    raise Interrupt if line.nil?

    line.scrub.strip.downcase
  end
end
