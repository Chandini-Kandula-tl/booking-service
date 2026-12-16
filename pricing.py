TICKET_PRICE = 200


def total_price(tickets):
    total = tickets * TICKET_PRICE
    if tickets >= 5:
        total = total - total * 10 // 100
    return total
