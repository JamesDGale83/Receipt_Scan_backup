"""
dummy_data.py — DEPRECATED, DO NOT RUN.

This script was used during early development to seed test data.
It has been superseded by proper user registration via the API.

To set up a fresh development environment:
  1. make db-create          # create the postgres DB
  2. make db-upgrade         # apply all Alembic migrations
  3. Register via the app or POST /auth/register

There is no seed data — all data is created through normal app usage.
"""

raise SystemExit(
    "dummy_data.py is deprecated. See the docstring above for setup instructions."
)