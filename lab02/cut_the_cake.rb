# frozen_string_literal: true

TEST_CASES = {
  # 1. Default
  '........ ..o..... ...o.... ........' => ['........ ..o.....', '...o.... ........'],
  # 2. Several solutions
  '.o...... ......o. ....o... ..o.....' => %w[.o...... ......o. ....o... ..o.....],
  # 3. Different shapes
  '.o.o.... ........ ....o... ........ .....o.. ........' => ['.o .. .. .. .. ..', '.o.... ......',
                                                              '..o... ......', '...o.. ......'],
  # 4. Impossible case
  '.o.o.... .o.o.... ........ ........ ........ ........' => [],
  # 5. Vertical cutting
  '.o..o. ...... ......' => ['.o. ... ...', '.o. ... ...'],
  # 6. Cross-cutting
  'o..o .... .... o..o' => ['o. ..', '.o ..', '.. o.', '.. .o'],
  # 7. Different shapes and different order
  'o.o ... ... .o.' => ['o. ..', 'o . . .', '.. .o'],
  # 8. Complex combined incision
  'o..... ...... .o.o.o ...... .....o' => ['o.....', '.. .o ..', '.. .o ..', '.. .o ..', '.....o'],
  # 9. Indivisible Area
  'o..o...' => [],
  # 10. Maximum Raisins
  'ooo ooo ooo' => %w[o o o o o o o o o]
}.freeze

def run_test_cases
  TEST_CASES.each_key do |cake|
    puts "Test Case ##{TEST_CASES.keys.index(cake) + 1}"
    result = cut_the_cake(cake)
    puts compare_results(result, cake)
  end
end

def compare_results(result, expected)
  result == TEST_CASES[expected] ? 'Test passed' : "Test failed, expected #{TEST_CASES[expected]}, but got #{result}"
end

def cut_the_cake(cake)
  grid = cake.split
  area = piece_area(grid)
  return [] unless area

  shapes = search_possible_shapes(grid.length, grid.first.length, area)
  visited = Array.new(grid.length) { Array.new(grid.first.length, false) }
  cut_into_pieces(grid, shapes, visited) || []
end

def piece_area(grid)
  raisins = grid.join.count('o')
  total = grid.length * grid.first.length
  total / raisins if raisins.positive? && (total % raisins).zero?
end

def search_possible_shapes(rows, cols, area)
  cols.downto(1).filter_map do |width|
    height, rest = area.divmod(width)
    [height, width] if rest.zero? && height <= rows
  end
end

def cut_into_pieces(grid, shapes, visited)
  start_pos = first_free_cell(visited)
  return [] unless start_pos

  shapes.each do |shape|
    piece = piece_ranges(start_pos, shape)
    next unless can_be_cut?(grid, visited, *piece)

    rest = cut_rest(grid, shapes, visited, piece)
    return [piece_text(grid, *piece), *rest] if rest
  end
  nil
end

def cut_rest(grid, shapes, visited, piece)
  mark(visited, *piece, true)
  rest = cut_into_pieces(grid, shapes, visited)
  mark(visited, *piece, false)
  rest
end

def first_free_cell(visited)
  visited.flatten.index(false)&.divmod(visited.first.length)
end

def piece_ranges(start_pos, shape)
  start_pos.zip(shape).map { |from, size| from...(from + size) }
end

def can_be_cut?(grid, visited, rows, cols)
  fits?(visited, rows, cols) && piece_text(grid, rows, cols).count('o') == 1
end

def fits?(visited, rows, cols)
  rows.end <= visited.length && cols.end <= visited.first.length && visited[rows.first][cols].none?
end

def piece_text(grid, rows, cols)
  grid[rows].map { |line| line[cols] }.join(' ')
end

def mark(visited, rows, cols, bool)
  rows.each { |row| visited[row].fill(bool, cols) }
end

run_test_cases
