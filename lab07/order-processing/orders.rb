# frozen_string_literal: true

ORDERS = [
  {
    id: 1,
    customer: 'Jane',
    amount: 1500,
    status: 'paid',
    category: 'books'
  },
  {
    id: 2,
    customer: 'John',
    amount: 400,
    status: 'pending',
    category: 'electronics'
  },
  {
    id: 3,
    customer: 'Finnick',
    amount: 1000,
    status: 'cancelled',
    category: 'clothing'
  }
].map(&:freeze).freeze

def discount(percent, &condition)
  ->(order) { condition.call(order) ? order[:amount] * (100 - percent) / 100.0 : order[:amount] }
end

DISCOUNTS = {
  '10% for orders over 1000' => discount(10) { |order| order[:amount] > 1000 },
  '5% for books' => discount(5) { |order| order[:category] == 'books' },
  '15% for electronics' => discount(15) { |order| order[:category] == 'electronics' }
}.freeze

DESCRIBE = proc do |order|
  "##{order[:id]} #{order[:customer]}: #{money(order[:amount])}, #{order[:category]}, #{order[:status]}"
end

def run
  print_orders('All orders:', ORDERS)
  print_orders('Paid orders:', paid_orders(ORDERS))
  print_discounts(ORDERS)
  print_stats(ORDERS)
end

def filter_orders(orders, &condition)
  orders.select(&condition)
end

def paid_orders(orders)
  filter_orders(orders) { |order| order[:status] == 'paid' }
end

def apply_discount(order, rule)
  order.merge(amount: rule.call(order))
end

def process_orders(orders, operation)
  orders.map(&operation)
end

def money(amount)
  format('%.2f', amount)
end

def print_orders(title, orders)
  puts title
  puts process_orders(orders, DESCRIBE)
  puts
end

def print_discounts(orders)
  DISCOUNTS.each do |title, rule|
    print_orders("#{title}:", orders.map { |order| apply_discount(order, rule) })
  end
end

def print_stats(orders)
  paid = paid_orders(orders)
  total = paid.map { |order| order[:amount] }.reduce(0, :+)
  average = paid.empty? ? 0 : total.to_f / paid.length

  puts "Total number of orders: #{orders.length}"
  puts "Paid orders: #{paid.length}"
  puts "Paid total: #{money(total)}"
  puts "Paid average: #{money(average)}"
end

run
