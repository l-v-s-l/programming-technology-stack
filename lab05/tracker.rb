# frozen_string_literal: true

require 'date'
require 'json'

$stdin.set_encoding(Encoding::UTF_8)

DATA_FILE = File.join(File.dirname(__FILE__), 'expenses.json')
CATEGORIES = %w[food transport study entertainment other].freeze
FIELDS = %w[id date amount_in_kopecks category description].freeze
MAX_DESCRIPTION_LENGTH = 200
ROW_FORMAT = '%-5s %-10s %10s  %-13s %s'
InvalidInput = Class.new(StandardError)

def run
  tracker = { expenses: load_expenses }
  puts "You've launched Expense Tracker!"
  process_commands(tracker)
end

def load_expenses
  return [] unless File.exist?(DATA_FILE)

  expenses, error = read_expenses(DATA_FILE)
  return expenses unless error

  puts "Cannot start: #{error}."
  puts "The file #{DATA_FILE} was not changed. Fix or move it and run the program again"
  exit 1
end

def read_expenses(path)
  text = File.read(path, encoding: 'UTF-8').delete_prefix("\uFEFF")
  return [nil, 'the file is not valid UTF-8 text'] unless text.valid_encoding?
  return [nil, 'the file is empty'] if text.strip.empty?

  parse_expenses(text)
rescue SystemCallError, IOError => e
  [nil, "the file cannot be read (#{e.message})"]
end

def parse_expenses(text)
  data = JSON.parse(text)
  error = collection_error(data)
  return [nil, error] if error

  [data.map { |expense| expense.merge('description' => expense['description'].strip) }, nil]
rescue JSON::ParserError
  [nil, 'the file is damaged or is not valid JSON']
end

def collection_error(data)
  return 'the top-level JSON value must be an array' unless data.is_a?(Array)

  data.each_with_index do |record, index|
    error = record_error(record)
    return "record ##{index + 1}: #{error}" if error
  end
  'record ids must be unique' unless data.map { |record| record['id'] }.uniq.length == data.length
end

def record_error(record)
  return 'record must be a JSON object' unless record.is_a?(Hash)
  return "record must have exactly these fields: #{FIELDS.join(', ')}" unless record.keys.sort == FIELDS.sort

  field_error(record)
end

def field_error(record)
  return 'id must be a positive integer' unless positive_integer?(record['id'])
  return 'date must be a real date in YYYY-MM-DD format' unless valid_date?(record['date'])
  return 'amount_in_kopecks must be a positive integer' unless positive_integer?(record['amount_in_kopecks'])
  return "category must be one of: #{CATEGORIES.join(', ')}" unless CATEGORIES.include?(record['category'])
  return if valid_description?(record['description'])

  "description must be 1-#{MAX_DESCRIPTION_LENGTH} characters long"
end

def positive_integer?(value)
  value.is_a?(Integer) && value.positive?
end

def valid_date?(text)
  text.is_a?(String) &&
    text.valid_encoding? &&
    text.match?(/\A\d{4}-\d{2}-\d{2}\z/) &&
    Date.valid_date?(*text.split('-').map(&:to_i))
end

def valid_description?(text)
  text.is_a?(String) &&
    text.valid_encoding? &&
    (1..MAX_DESCRIPTION_LENGTH).cover?(text.strip.length)
end

def process_commands(tracker)
  loop do
    print_menu
    command = ask('Your choice: ')
    break if command == '0'

    handle_command(tracker, command)
  rescue InvalidInput
    puts 'Error: input is not valid UTF-8 text.'
  end
  puts 'Goodbye!'
end

def print_menu
  puts <<~TEXT
    1. Add an expense
    2. Show all expenses
    3. Filter expenses by category and period
    4. Delete an expense
    5. Show statistics
    6. Import expenses from a JSON file
    0. Exit
  TEXT
end

def ask(question)
  print question
  read_line
end

def read_line
  line = $stdin.gets
  exit if line.nil?
  raise InvalidInput unless line.valid_encoding?

  line.strip
end

def handle_command(tracker, command)
  case command
  when '1' then add_expense(tracker)
  when '2' then show_expenses(tracker[:expenses])
  when '3' then filter_expenses(tracker)
  when '4' then delete_expense(tracker)
  when '5' then print_stats(tracker[:expenses])
  when '6' then import_expenses(tracker)
  else puts 'Error: unknown command, enter a number from 0 to 6.'
  end
end

def add_expense(tracker)
  expense = read_expense(tracker[:expenses])
  error = record_error(expense)
  return puts("Error: #{error}.") if error

  puts "Expense added with id #{expense['id']}." if commit(tracker, tracker[:expenses] + [expense])
end

def read_expense(expenses)
  date = ask('Date (YYYY-MM-DD): ')
  amount = ask('Amount in kopecks (e.g. 12550 for 125.50): ')
  category = ask("Category (#{CATEGORIES.join(', ')}): ").downcase
  description = ask('Description: ')
  {
    'id' => next_id(expenses),
    'date' => date,
    'amount_in_kopecks' => parse_amount(amount),
    'category' => category,
    'description' => description
  }
end

def next_id(expenses)
  (expenses.map { |expense| expense['id'] }.max || 0) + 1
end

def parse_amount(text)
  text.to_i if text.match?(/\A\d+\z/)
end

def commit(tracker, expenses)
  return false unless save_expenses(expenses)

  tracker[:expenses] = expenses
  true
end

def save_expenses(expenses)
  temp_file = "#{DATA_FILE}.tmp"
  File.write(temp_file, "#{JSON.pretty_generate(expenses)}\n")
  File.rename(temp_file, DATA_FILE)
  true
rescue SystemCallError, IOError, JSON::JSONError => e
  puts "Error: could not save the data (#{e.message}). Nothing was changed."
  false
ensure
  File.delete(temp_file) if temp_file && File.file?(temp_file)
end

def show_expenses(expenses)
  print_table(expenses)
  puts "Total: #{money(sum_amounts(expenses))}"
end

def print_table(expenses)
  return puts('No expenses found.') if expenses.empty?

  puts format(ROW_FORMAT, 'ID', 'Date', 'Amount', 'Category', 'Description')
  expenses.sort_by { |expense| [expense['date'], expense['id']] }.each { |expense| print_row(expense) }
end

def print_row(expense)
  description = expense['description'].gsub(/[[:cntrl:]]/, ' ')
  amount = money(expense['amount_in_kopecks'])
  puts format(ROW_FORMAT, expense['id'], expense['date'], amount, expense['category'], description)
end

def money(kopecks)
  whole, fraction = kopecks.divmod(100)
  "#{whole}.#{fraction.to_s.rjust(2, '0')}"
end

def sum_amounts(expenses)
  expenses.sum { |expense| expense['amount_in_kopecks'] }
end

def filter_expenses(tracker)
  category = ask_optional("Category (#{CATEGORIES.join(', ')}, Enter for all): ")&.downcase
  from, to = ask_period
  error = filter_error(category, from, to)
  return puts("Error: #{error}.") if error

  show_expenses(select_expenses(tracker[:expenses], category, from, to))
end

def ask_optional(question)
  text = ask(question)
  text unless text.empty?
end

def ask_period
  from = ask_optional('Start date (YYYY-MM-DD, Enter for no limit): ')
  to = ask_optional('End date (YYYY-MM-DD, Enter for no limit): ')
  [from, to]
end

def filter_error(category, from, to)
  return "category must be one of: #{CATEGORIES.join(', ')}" unless category.nil? || CATEGORIES.include?(category)

  period_error(from, to)
end

def period_error(from, to)
  return 'dates must be real dates in YYYY-MM-DD format' unless [from, to].compact.all? { |date| valid_date?(date) }
  return unless from && to && from > to

  'the start date cannot be later than the end date'
end

def select_expenses(expenses, category, from, to)
  expenses.select do |expense|
    (category.nil? || expense['category'] == category) &&
      (from.nil? || expense['date'] >= from) &&
      (to.nil? || expense['date'] <= to)
  end
end

def delete_expense(tracker)
  expense = find_expense(tracker[:expenses])
  return unless expense && confirm_deletion(expense)

  remaining = tracker[:expenses].reject { |item| item['id'] == expense['id'] }
  puts 'Expense deleted.' if commit(tracker, remaining)
end

def find_expense(expenses)
  text = ask('Id of the expense to delete: ')
  return puts('Error: id must be a positive integer.') unless text.match?(/\A\d+\z/)

  expense = expenses.find { |item| item['id'] == text.to_i }
  puts "Error: there is no expense with id #{text.to_i}." unless expense
  expense
end

def confirm_deletion(expense)
  print_table([expense])
  confirmed = %w[y yes].include?(ask('Delete this expense? (y/n): ').downcase)
  puts 'Deletion cancelled.' unless confirmed
  confirmed
end

def print_stats(expenses)
  puts "Total: #{money(sum_amounts(expenses))}"
  print_category_totals(expenses)
  puts 'Largest expense(s):'
  print_table(largest(expenses))
  print_period_sum(expenses)
end

def print_category_totals(expenses)
  puts 'By category:'
  CATEGORIES.each do |category|
    total = sum_amounts(select_expenses(expenses, category, nil, nil))
    puts "  #{category.ljust(13)} #{money(total)}"
  end
end

def largest(expenses)
  top = expenses.map { |expense| expense['amount_in_kopecks'] }.max
  expenses.select { |expense| expense['amount_in_kopecks'] == top }
end

def print_period_sum(expenses)
  puts 'Sum for a period (press Enter twice to skip):'
  from, to = ask_period
  return if from.nil? && to.nil?

  error = period_error(from, to)
  return puts("Error: #{error}.") if error

  selected = select_expenses(expenses, nil, from, to)
  puts 'No expenses found for this period' if selected.empty?
  puts "Sum for the period: #{money(sum_amounts(selected))}"
end

def import_expenses(tracker)
  imported, error = read_import(tracker, ask_path('Path to the JSON file: '))
  return puts("Import failed: #{error}. No expenses were added") if error
  return puts('The file contains no expenses, nothing to import') if imported.empty?

  puts "Imported #{imported.length} expense(s)" if commit(tracker, tracker[:expenses] + imported)
end

def ask_path(question)
  ask(question).sub(/\A(["'])(.*)\1\z/, '\2')
end

def read_import(tracker, path)
  return [nil, 'file not found'] if path.include?("\0") || !File.file?(path)

  imported, error = read_expenses(path)
  return [nil, error] if error

  conflicts = imported.map { |expense| expense['id'] } & tracker[:expenses].map { |expense| expense['id'] }
  conflicts.empty? ? [imported, nil] : [nil, "these ids already exist: #{conflicts.first(10).join(', ')}"]
end

run
