# ST0525 Database Systems CA1

Online shopping web application built with Node.js, Express, and PostgreSQL for ST0525 Database Systems (AY26/27 Semester 2).

## Prerequisites

- Node.js (v18 or later) and npm
- PostgreSQL 18 (with pgAdmin 4)

## Database Setup

1. Create a PostgreSQL database named `ecommerce`.
2. Restore the initial database backup or run the SQL scripts in `ecommerce/` in this order:
   1. `ecommerce/CreateDbTable.sql`
   2. `ecommerce/SeedData.sql`
   3. `ecommerce/functions_&_stored_procedures.sql`

## Environment Configuration

Create a `.env` file inside `ecommerce/` with your local PostgreSQL and JWT settings:

```env
PORT=3000
DB_HOST=localhost
DB_PORT=5432
DB_USER=postgres
DB_PASSWORD=your_postgres_password
DB_NAME=ecommerce
JWT_SECRET=your_jwt_secret
JWT_EXPIRES_IN=1d
```

## Running the Application

```bash
cd ecommerce
npm install
npm run dev
```

Open `http://localhost:3000` in your browser.

## Demo Accounts

- Admin: `admin` / `Password1!`
- Customer: `johnsmith` / `Password1!`
