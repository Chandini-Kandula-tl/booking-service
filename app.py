import os
import platform

from flask import Flask, render_template, request

from pricing import TICKET_PRICE, total_price

ENVIRONMENT = os.environ.get("ENVIRONMENT", "Development")

app = Flask(__name__)


@app.get("/")
def booking_page():
    tickets = request.args.get("tickets", default=1, type=int)
    tickets = min(max(tickets, 1), 20)
    total = total_price(tickets)
    return render_template(
        "index.html",
        tickets=tickets,
        price=TICKET_PRICE,
        total=total,
        saving=tickets * TICKET_PRICE - total,
        environment=ENVIRONMENT,
        python_version=platform.python_version(),
    )


if __name__ == "__main__":
    local = ENVIRONMENT == "Development"
    app.run(host="127.0.0.1" if local else "0.0.0.0", port=8080, debug=local)
