require "csv"
require "json"
require "fileutils"

CSV_PATH = File.join(__dir__, "data", "students.csv")
OUTPUT_DIR = File.join(__dir__, "output")
OUTPUT_PATH = File.join(OUTPUT_DIR, "report.json")
PASS_SCORE = 60

def check_file
  return if File.exist?(CSV_PATH)

  warn "Файл не знайдено: #{CSV_PATH}"
  exit 1
end

def read_rows
  CSV.read(CSV_PATH, headers: true, encoding: "UTF-8")
end

def parse_score(value)
  score = Integer(value, 10)
  score.between?(0, 100) ? score : nil
rescue ArgumentError, TypeError
  nil
end

def split_rows(rows)
  scores = []
  invalid_rows = []

  rows.each.with_index(1) do |row, number|
    score = parse_score(row["score"])
    if score
      scores << score
    else
      invalid_rows << number
    end
  end

  [scores, invalid_rows]
end

def average(scores)
  return 0.0 if scores.empty?

  (scores.sum.to_f / scores.size).round(1)
end

def passed_count(scores)
  scores.count { |score| score >= PASS_SCORE }
end

def build_report(total, scores, invalid_rows)
  {
    total: total,
    valid: scores.size,
    invalid_rows: invalid_rows,
    average: average(scores),
    passed: passed_count(scores)
  }
end

def write_report(report)
  FileUtils.mkdir_p(OUTPUT_DIR)
  File.write(OUTPUT_PATH, JSON.pretty_generate(report), encoding: "UTF-8")
end

def main
  check_file
  rows = read_rows
  scores, invalid_rows = split_rows(rows)
  warn "Некоректні рядки: #{invalid_rows.join(', ')}" unless invalid_rows.empty?
  write_report(build_report(rows.size, scores, invalid_rows))
  puts "Звіт збережено: #{OUTPUT_PATH}"
end

main
