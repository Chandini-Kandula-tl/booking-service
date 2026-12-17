from app import app
from pricing import total_price


def test_one_ticket():
    assert total_price(1) == 200


def test_four_tickets():
    assert total_price(4) == 800


def test_booking_page_opens():
    page = app.test_client().get("/?tickets=2")
    assert page.status_code == 200
    assert "₹400" in page.text

def test_five_tickets():
    assert total_price(5) == 900 No newline at end of file