# frozen_string_literal: true

require 'csv'
require 'fileutils'

DATA_FILE = (ARGV[0] || File.join(File.dirname(__FILE__), 'students.csv')).freeze
REPORT_NAME = 'report.txt'
REPORT_FILE = File.join(File.dirname(DATA_FILE), REPORT_NAME).freeze
FIELDS = %i[name subject grade].freeze
HEADERS = FIELDS.map(&:to_s).freeze
NAME_PATTERN = /\A[[:alpha:]][[:alpha:] '’-]*\z/.freeze
ROW_FORMAT = '%<number>-4s %<name>-15s %<subject>-15s %<grade>5s'

CSV_OPTIONS = {
  headers: true,
  skip_blanks: true,
  encoding: 'bom|utf-8',
  header_converters: ->(header) { header.to_s.strip.downcase }
}.freeze

ERRORS = {
  name: 'Name must contain only letters, spaces, apostrophes and hyphens',
  subject: 'Subject must contain at least one letter',
  grade: 'Grade must be an integer from 0 to 100'
}.freeze

PARSERS = {
  name: ->(text) { text if text.match?(NAME_PATTERN) },
  subject: ->(text) { text if text.match?(/[[:alpha:]]/) },
  grade: ->(text) { parse_grade(text) }
}.freeze

ACTIONS = {
  '1' => :show_grades,
  '2' => :show_student_averages,
  '3' => :show_extremes,
  '4' => :show_subject_averages,
  '5' => :search_student,
  '6' => :add_grade,
  '7' => :edit_grade,
  '8' => :delete_grade,
  '9' => :save_report
}.freeze

MENU = <<~TEXT
  ~~~~~ Student Performance ~~~~~
  1. Show all grades
  2. Average grade of each student
  3. Highest and lowest average grade
  4. Average grade by subject
  5. Find a student by name
  6. Add a grade
  7. Edit a grade
  8. Delete a grade
  9. Save report to #{REPORT_NAME}
  0. Exit
TEXT

def run
  $stdin.set_encoding(Encoding::UTF_8)
  records = load_records
  return puts('Fix the file and run the program again') unless records

  loop do
    puts MENU
    choice = ask('Your choice: ')
    break if choice.nil? || choice == '0'

    handle_choice(choice, records)
  end
  puts 'Bye!'
end

def handle_choice(choice, records)
  action = ACTIONS[choice]
  return puts('Please choose a number from 0 to 9 :(') unless action
  return puts('No data yet, add a grade first :(') if records.empty? && action != :add_grade

  send(action, records)
end

def ask(text)
  print text
  $stdin.gets&.scrub&.strip
end

def ask_field(field, current = nil)
  loop do
    hint = current ? " [#{current}]" : ''
    input = ask("#{field.to_s.capitalize}#{hint}: ")
    return current if input.nil? || input.empty?

    value = parse_field(field, input)
    return value unless value.nil?

    puts "#{ERRORS[field]} :("
  end
end

def parse_field(field, text)
  PARSERS.fetch(field).call(text)
end

def parse_grade(text)
  grade = Integer(text, 10, exception: false)
  grade if grade&.between?(0, 100)
end

def choose_index(records)
  puts table_lines(numbered(records))
  input = ask('Record number (Enter to cancel): ')
  return if input.nil? || input.empty?

  number = Integer(input, 10, exception: false)
  return number - 1 if number&.between?(1, records.size)

  puts 'No such record :('
end

def load_records
  unless File.exist?(DATA_FILE)
    puts "File #{DATA_FILE} not found, it will be created when you add a grade"
    return []
  end

  table = read_table
  return unless table

  headers = table.headers.compact.reject(&:empty?)
  return empty_file if headers.empty?
  return wrong_header(headers) unless headers == HEADERS

  parse_rows(table)
end

def read_table
  CSV.read(DATA_FILE, **CSV_OPTIONS)
rescue CSV::MalformedCSVError, SystemCallError => e
  puts "Cannot read #{DATA_FILE}: #{e.message}"
end

def empty_file
  puts "File #{DATA_FILE} is empty"
  []
end

def wrong_header(headers)
  puts "Wrong header: #{headers.join(',')}. Expected: #{HEADERS.join(',')}"
end

def parse_rows(table)
  records = table.each_with_index.filter_map do |row, index|
    record = build_record(row)
    puts "Data row #{index + 1} skipped: invalid data :(" unless record
    record
  end
  return if records.size < table.size && !backup_data

  puts 'The file has no valid records.' if records.empty?
  records
end

def backup_data
  FileUtils.cp(DATA_FILE, "#{DATA_FILE}.bak")
  puts "Original file copied to #{DATA_FILE}.bak"
  true
rescue SystemCallError => e
  puts "Could not create a backup: #{e.message} :("
  false
end

def build_record(row)
  return if row.fields.drop(FIELDS.size).any? { |value| !value.to_s.strip.empty? }

  record = FIELDS.to_h { |field| [field, parse_field(field, row[field.to_s].to_s.strip)] }
  record unless record.value?(nil)
end

def save_records(records)
  temp_file = "#{DATA_FILE}.tmp"
  CSV.open(temp_file, 'w', encoding: 'utf-8') do |csv|
    csv << HEADERS
    records.each { |record| csv << record.values_at(*FIELDS) }
  end
  File.rename(temp_file, DATA_FILE)
  true
rescue SystemCallError => e
  puts "Could not save #{DATA_FILE}: #{e.message} :("
  false
end

def commit(records, updated, message)
  return unless save_records(updated)

  records.replace(updated)
  puts message
end

def average(records)
  records.sum { |record| record[:grade] }.fdiv(records.size)
end

def averages_by(records, key)
  groups = records.group_by { |record| record[key].downcase.squeeze(' ') }
  groups.values.to_h { |group| [group.first[key].squeeze(' '), average(group)] }
end

def numbered(records)
  records.each_with_index.map { |record, index| [record, index + 1] }
end

def table_lines(rows)
  header = format(ROW_FORMAT, number: '#', name: 'Name', subject: 'Subject', grade: 'Grade')
  lines = rows.map { |record, number| format(ROW_FORMAT, number: number, **record) }
  [header, *lines]
end

def average_lines(averages)
  averages.sort_by { |title, value| [-value, title] }
          .map { |title, value| format('%<title>-15s %<value>6.2f', title: title, value: value) }
end

def extremes_lines(averages)
  worst, best = averages.values.minmax
  [['Highest', best], ['Lowest', worst]].map do |label, value|
    names = averages.select { |_, average| average == value }.keys.join(', ')
    format('%<label>s average: %<value>.2f (%<names>s)', label: label, value: value, names: names)
  end
end

def summary_lines(records, averages)
  [
    'STATISTICAL REPORT',
    "Date: #{Time.now.strftime('%Y-%m-%d %H:%M')}",
    "Students: #{averages.size}",
    "Subjects: #{averages_by(records, :subject).size}",
    "Grades: #{records.size}",
    format('Overall average: %.2f', average(records))
  ]
end

def report_sections(records)
  averages = averages_by(records, :name)
  [
    summary_lines(records, averages),
    ['All grades:', *table_lines(numbered(records))],
    ['Average by student:', *average_lines(averages)],
    extremes_lines(averages),
    ['Average by subject:', *average_lines(averages_by(records, :subject))]
  ]
end

def show_grades(records)
  puts table_lines(numbered(records))
end

def show_student_averages(records)
  puts average_lines(averages_by(records, :name))
end

def show_extremes(records)
  puts extremes_lines(averages_by(records, :name))
end

def show_subject_averages(records)
  puts average_lines(averages_by(records, :subject))
end

def find_students(records, query)
  numbered(records).select { |record, _| record[:name].downcase.include?(query.downcase) }
end

def search_student(records)
  query = ask('Enter a name or part of it: ')
  return if query.nil? || query.empty?

  found = find_students(records, query)
  return puts('No students found :(') if found.empty?

  puts table_lines(found), '', 'Average grade:', average_lines(averages_by(found.map(&:first), :name))
end

def add_grade(records)
  puts 'Leave a field empty to cancel'
  record = {}
  FIELDS.each do |field|
    value = ask_field(field)
    return puts('Cancelled') unless value

    record[field] = value
  end
  commit(records, records + [record], 'Grade added')
end

def edit_grade(records)
  index = choose_index(records)
  return unless index

  puts 'Press Enter to keep the current value'
  old_record = records[index]
  updated = records.dup
  updated[index] = FIELDS.to_h { |field| [field, ask_field(field, old_record[field])] }
  commit(records, updated, 'Grade updated')
end

def delete_grade(records)
  index = choose_index(records)
  return unless index

  answer = ask("Delete record ##{index + 1}? (y/n): ")
  return puts('Cancelled') unless %w[y yes].include?(answer&.downcase)

  updated = records.dup
  updated.delete_at(index)
  commit(records, updated, 'Grade deleted')
end

def save_report(records)
  text = report_sections(records).map { |section| section.join("\n") }.join("\n\n")
  File.write(REPORT_FILE, "#{text}\n", encoding: 'utf-8')
  puts "Report saved to #{REPORT_FILE}"
rescue SystemCallError => e
  puts "Could not save the report: #{e.message} :("
end

begin
  run
rescue Interrupt
  puts "\nBye!"
end
