# frozen_string_literal: true

USERS = [
  {
    name: 'Yo',
    age: 25,
    email: 'yo.terrier@gmail.com',
    password: 'MyStrongPassword123'
  },
  {
    name: 'John',
    age: 16,
    email: 'john.dou@yahoo.com',
    password: 'idk',
    parent_email: 'jane.dou@yahoo.com'
  },
  {
    name: 'Finneas',
    age: 21,
    email: 'Rubish',
    password: 'Qwerty123'
  },
  {
    name: 'Kate',
    age: 35,
    email: 'kate.moss@outlook.com',
    password: 'Password1'
  },
  {
    name: 'Olha',
    age: 19,
    email: 'olha@example.com',
    password: 'Abcdefg1'
  }
].map(&:freeze).freeze

def rule(message, &check)
  ->(value) { message unless check.call(value) }
end

def create_min_length_validator(length)
  rule("Minimum length is #{length} characters") { |value| value.is_a?(String) && value.length >= length }
end

def create_pattern_validator(message, pattern)
  rule(message) { |value| value.is_a?(String) && value.match?(pattern) }
end

NAME_RULE = rule('Name must be a string of 3 to 30 characters') do |value|
  value.is_a?(String) && value.strip.length.between?(3, 30)
end

AGE_RULE = rule('Age must be between 18 and 100') do |value|
  value.is_a?(Integer) && value.between?(18, 100)
end

EMAIL_RULE = create_pattern_validator('Invalid email', /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/)

PASSWORD_RULES = [
  create_min_length_validator(8),
  create_pattern_validator('Password must contain a digit', /\d/),
  create_pattern_validator('Password must contain an uppercase letter', /[[:upper:]]/)
].freeze

PARENT_EMAIL_RULE = rule('A valid parent email is required under 21') { |value| EMAIL_RULE.call(value).nil? }

VALIDATORS = {
  name: [NAME_RULE],
  age: [AGE_RULE],
  email: [EMAIL_RULE],
  password: PASSWORD_RULES
}.transform_values(&:freeze).freeze

UNDER_21 = proc { |user| user[:age].is_a?(Integer) && user[:age] < 21 }

def run
  process_users(USERS) do |user|
    print_report(user, validate_user(user, validators_for(user)))
  end
end

def validate(value, rules)
  rules.filter_map { |check| check.call(value) }
end

def validators_for(user)
  return VALIDATORS unless UNDER_21.call(user)

  VALIDATORS.merge(parent_email: [PARENT_EMAIL_RULE].freeze)
end

def validate_user(user, validators)
  validators.to_h { |field, rules| [field, validate(user[field], rules)] }
end

def process_users(users, &block)
  users.each(&block)
end

def print_report(user, errors)
  puts "User: #{user[:name]}"
  errors.each do |field, messages|
    puts "  #{field}: #{messages.empty? ? 'OK' : messages.join('; ')}"
  end
  puts
end

run
