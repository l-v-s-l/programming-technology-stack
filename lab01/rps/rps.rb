# frozen_string_literal: true

BEATS = {
  'rock' => 'scissors',
  'scissors' => 'paper',
  'paper' => 'rock'
}.freeze

CHOICES = BEATS.keys.freeze

def play_game
  stats = { user_wins: 0, computer_wins: 0, draws: 0, rounds: 0 }

  loop do
    user_choice = fetch_choice
    break if user_choice.nil?

    computer_choice = make_computer_decision

    stats[:rounds] += 1
    compare_choices(user_choice, computer_choice, stats)

    break unless play_again?
  end

  print_stats(stats)
end

def fetch_choice
  loop do
    puts "Make a choice: #{CHOICES.join(', ')}."
    print 'Your choice: '
    input = gets
    return nil if input.nil?

    user_choice = input.strip.downcase
    return user_choice if CHOICES.include?(user_choice)

    puts "Playing this game for the first time? There are only #{CHOICES.size} options to choose from :("
  end
end

def make_computer_decision
  choice = CHOICES.sample
  puts "Computer choice: #{choice}"
  choice
end

def compare_choices(user_choice, computer_choice, stats)
  if user_choice == computer_choice
    puts 'Draw!'
    stats[:draws] += 1
  elsif BEATS[user_choice] == computer_choice
    puts 'You win!'
    stats[:user_wins] += 1
  else
    puts 'Computer wins!'
    stats[:computer_wins] += 1
  end
end

def print_stats(stats)
  puts '========================='
  puts 'Game stat:'
  puts "Total number of rounds: #{stats[:rounds]}"
  puts "User wins: #{stats[:user_wins]}"
  puts "Computer wins: #{stats[:computer_wins]}"
  puts "Draws: #{stats[:draws]}"
  puts '========================='
end

def play_again?
  print 'Do you want to play again? (y/n): '
  answer = gets&.strip&.downcase
  %w[y yes].include?(answer)
end

play_game
