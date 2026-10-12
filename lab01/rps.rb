def play_game
  user_wins = 0
  computer_wins = 0
  draws = 0
  rounds = 0

  beats = { "rock" => "scissors", "scissors" => "paper", "paper" => "rock" }
  choices = beats.keys

  loop do
    puts "Make a choice: rock, paper or scissors."
    print "Your choice: "
    user_choice = gets
    break if user_choice.nil?
    user_choice = user_choice.scan(/[[:alpha:]]+/).first.to_s.downcase

    unless choices.include?(user_choice)
      puts "Playing this game for the first time? There are only 3 options to choose from :("
      next
    end

    computer_choice = choices.sample
    puts "Computer choice: #{computer_choice}"

    rounds += 1

    if user_choice == computer_choice
      puts "Draw!"
      draws += 1
    elsif beats[user_choice] == computer_choice
      puts "You win!"
      user_wins += 1
    else
      puts "Computer wins!"
      computer_wins += 1
    end

    puts "========================="
    puts "Game stat:"
    puts "Rounds: #{rounds}"
    puts "User wins: #{user_wins}"
    puts "Computer wins: #{computer_wins}"
    puts "Draws: #{draws}"
    puts "========================="

    print "Do you want to play again? (y/n): "
    answer = gets.to_s.scan(/[[:alpha:]]+/).first.to_s.downcase

    break unless answer == "y" || answer == "yes"
  end

  puts "~~~~~~~~~~~~~~~~~~~~~~~~~"
  puts "Game over!"
  puts "Total number of rounds: #{rounds}"
  puts "User wins: #{user_wins}"
  puts "Computer wins: #{computer_wins}"
  puts "Draws: #{draws}"
  puts "~~~~~~~~~~~~~~~~~~~~~~~~~"
end

play_game
