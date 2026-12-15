# Start from a ready-made Python image
FROM python:3.12-slim

WORKDIR /app

# Copy the code and install the libraries
COPY . .
RUN pip install -r requirements.txt

# Start the application
ENV ENVIRONMENT=Production
CMD ["python", "app.py"]
