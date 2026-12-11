# Internal Wallet System

An API-only Ruby on Rails application that provides generic wallets for
different entity types and records money movements in a transactional ledger.
The assessment also includes a standalone `LatestStockPrice` library that
integrates with a configurable RapidAPI provider.

## Table of contents

- [Overview](#overview)
- [Technology stack](#technology-stack)
- [Prerequisites](#prerequisites)
- [Getting started](#getting-started)
- [Database configuration](#database-configuration)
- [User provisioning](#user-provisioning)
- [Authentication and sessions](#authentication-and-sessions)
- [API reference](#api-reference)
- [Wallet and ledger design](#wallet-and-ledger-design)
- [Transaction rules](#transaction-rules)
- [LatestStockPrice library](#lateststockprice-library)
- [Running tests and code checks](#running-tests-and-code-checks)
- [Postman testing](#postman-testing)
- [Security notes](#security-notes)
- [Known limitations and follow-up work](#known-limitations-and-follow-up-work)

## Overview

The application implements a generic wallet system for entities such as:

- `User`
- `Team`
- `Stock`

Each entity owns one wallet. Wallet balances are derived from ledger
transactions rather than maintained as a separately editable balance field.

The application supports:

- Reading the authenticated user's wallet and transaction history.
- Withdrawing money from the authenticated user's wallet.
- Transferring money to another wallet.
- Depositing money through a separately protected operation.
- Session-based authentication without an external authentication gem.
- A configurable `LatestStockPrice` Ruby library.

There is no public signup endpoint. User accounts must be provisioned through
an authorized administrative or operational process.

## Technology stack

| Component | Technology |
| --- | --- |
| Language | Ruby 4.0.10 |
| Framework | Ruby on Rails 8.1.4.1 |
| Database | PostgreSQL 18 |
| Authentication | Rails sessions and `has_secure_password` |
| Password hashing | BCrypt |
| Automated tests | RSpec / RSpec Rails |
| HTTP client | Ruby standard library (`Net::HTTP`) |
| External stock-price provider | RapidAPI, configured by environment variables |

Use the versions specified by `.ruby-version` and `Gemfile.lock` when available.
The versions above describe the development environment used for this project.

## Prerequisites

Install the following before setting up the application:

1. Ruby version specified in `.ruby-version`.
2. Bundler compatible with the installed Ruby version.
3. PostgreSQL 18, including a running PostgreSQL service.
4. Git.
5. Optional: Postman for manual API testing.

On Windows, run the commands below from PowerShell in the project directory.

## Getting started

### 1. Clone the repository

```powershell
git clone <GITHUB_REPOSITORY_URL>
cd internal-wallet-system
```

Replace `<GITHUB_REPOSITORY_URL>` with the repository URL.

### 2. Install dependencies

```powershell
bundle install
```

### 3. Configure PostgreSQL

Set the database environment variables required by `config/database.yml`.
See [Database configuration](#database-configuration).

### 4. Create and migrate the development database

```powershell
bundle exec rails db:create
bundle exec rails db:migrate
```

The migrations create the application tables, backfill wallets for existing
owners that do not yet have one, and add database-level integrity constraints.

### 5. Start the Rails server

```powershell
bundle exec rails server
```

The API is available at:

```text
http://localhost:3000
```

Stop the server with `Ctrl+C`.

## Database configuration

The application uses PostgreSQL. Configure the variables read by
`config/database.yml`.

| Variable | Development default / example | Description |
| --- | --- | --- |
| `POSTGRES_USER` | `postgres` | PostgreSQL user |
| `POSTGRES_PASSWORD` | Set locally | PostgreSQL password |
| `POSTGRES_HOST` | `127.0.0.1` | PostgreSQL host |
| `POSTGRES_PORT` | `5432` | PostgreSQL port |
| `POSTGRES_DATABASE` | Environment-specific | Database name, if used by the configuration |
| `RAILS_MAX_THREADS` | `5` | Active Record connection pool size |

The exact database name and defaults are defined in `config/database.yml`.
Do not commit database passwords. Use environment variables or an approved
secrets manager for non-local environments.

Example PowerShell settings for a local development session:

```powershell
$env:POSTGRES_USER = "postgres"
$env:POSTGRES_PASSWORD = "<YOUR_LOCAL_POSTGRES_PASSWORD>"
$env:POSTGRES_HOST = "127.0.0.1"
$env:POSTGRES_PORT = "5432"
```

Adjust these values to match your local PostgreSQL installation and
`config/database.yml`.

### Test database setup

The RSpec configuration intentionally does not run pending migrations
automatically. Prepare the test database explicitly:

```powershell
$env:RAILS_ENV = "test"
bundle exec rails db:create
bundle exec rails db:migrate
Remove-Item Env:RAILS_ENV -ErrorAction SilentlyContinue
```

Check migration status for the test environment:

```powershell
$env:RAILS_ENV = "test"
bundle exec rails db:migrate:status
Remove-Item Env:RAILS_ENV -ErrorAction SilentlyContinue
```

Do not point the test environment at a development or production database.
Test setup and cleanup must remain isolated from business data.

## User provisioning

There is no public registration endpoint by design. Create accounts only
through an authorized provisioning process.

The `User` model uses `has_secure_password`; passwords are stored as BCrypt
digests, not as plain text. Creating a `User`, `Team`, or `Stock` through the
models automatically creates its associated wallet.

For a local development environment, an operator can provision a user through
a controlled Rails process. Example Rails console commands:

```ruby
user = User.create!(
  name: "Test User",
  email: "test.user@example.test",
  password: "ChangeThisLocalPassword!",
  password_confirmation: "ChangeThisLocalPassword!"
)

puts "User ID: #{user.id}"
puts "Wallet ID: #{user.wallet.id}"
puts "Wallet balance: #{user.wallet.balance}"
```

Do not use the example password outside a disposable local environment.
If Rails Console cannot start in a particular Ruby/Windows setup, use a
controlled `rails runner` script instead. Never add real user credentials or
passwords to source control.

To prepare a local opening balance for API testing, use an authorized
provisioning process that records a `Credit` through the wallet deposit
service. Do not update a wallet balance directly; the balance is derived from
ledger records.

## Authentication and sessions

Authentication is implemented with Rails sessions and `has_secure_password`.
No external authentication framework is used.

- `POST /login` authenticates an existing user.
- The successful login response sets a Rails session cookie.
- Authenticated API requests must send that cookie.
- `DELETE /logout` clears the session.
- No signup endpoint is provided.

Session cookies are configured as HTTP-only, use `SameSite=Lax`, expire after
12 hours, and have the `Secure` flag enabled in production. Configure
`secret_key_base` through Rails credentials or the deployment environment.

Because authentication is cookie-based, browser-based clients must use HTTPS
in production and should review CSRF and origin protections as part of the
deployment security review.

## API reference

Base URL for local development:

```text
http://localhost:3000
```

All API examples below are raw HTTP/JSON examples and can be reproduced in
Postman or another HTTP client.

### Common headers

For JSON requests:

```http
Accept: application/json
Content-Type: application/json
```

After login, retain and send the session cookie for authenticated requests.
Use the same host consistently (for example, `localhost`) so the cookie is
sent to the expected origin.

### Endpoint summary

| Method | Endpoint | Authentication | Description |
| --- | --- | --- | --- |
| `POST` | `/login` | No | Sign in with an existing account |
| `DELETE` | `/logout` | Yes | Clear the current session |
| `GET` | `/api/wallet` | Yes | Read the current user's wallet |
| `GET` | `/api/wallet/transactions` | Yes | Read the current user's wallet transactions |
| `POST` | `/api/wallet/transactions` | Yes | Perform a withdraw, transfer, or authorized deposit |

### 1. Login

```http
POST /login
Content-Type: application/json
Accept: application/json

{
  "email": "user@example.test",
  "password": "your-password"
}
```

A successful login returns user/session information and a session cookie.
Invalid credentials return `401 Unauthorized`.

### 2. Logout

```http
DELETE /logout
Accept: application/json
```

The request must include the session cookie. The application clears the
session when logout succeeds.

### 3. Read the current user's wallet

```http
GET /api/wallet
Accept: application/json
```

Example response shape:

```json
{
  "id": 12,
  "owner_type": "User",
  "owner_id": 7,
  "balance": "250.00"
}
```

The values above are illustrative. The endpoint returns the authenticated
user's wallet, not an arbitrary wallet selected by the client.

Unauthenticated requests return `401 Unauthorized`.

### 4. Read transaction history

```http
GET /api/wallet/transactions
Accept: application/json
```

The response contains transactions associated with the authenticated user's
wallet. It does not grant access to other users' wallet histories.

### 5. Withdraw

```http
POST /api/wallet/transactions
Content-Type: application/json
Accept: application/json

{
  "operation": "withdraw",
  "amount": "25.00",
  "reference": "withdrawal-123"
}
```

The source wallet is taken from the authenticated session. Clients must not
select another user's source wallet.

The amount must be positive, finite, and supported by the ledger's two-decimal
precision. A withdrawal that would make the balance negative is rejected.

### 6. Transfer

```http
POST /api/wallet/transactions
Content-Type: application/json
Accept: application/json

{
  "operation": "transfer",
  "amount": "10.00",
  "target_wallet_id": 42,
  "reference": "transfer-123"
}
```

The source wallet is taken from the authenticated user. The client supplies
only the recipient's `target_wallet_id`.

The application does not expose the recipient's wallet balance or transaction
history through this operation. Transfers to the same wallet are rejected.

### 7. Deposit

```http
POST /api/wallet/transactions
Content-Type: application/json
Accept: application/json
X-Wallet-Deposit-Token: <DEPOSIT_TOKEN>

{
  "operation": "deposit",
  "amount": "50.00",
  "reference": "deposit-123"
}
```

Deposit requires both an authenticated session and a matching
`X-Wallet-Deposit-Token` header. The server reads the expected token from
`WALLET_DEPOSIT_TOKEN`. Deposits are rejected if the token is unset or
incorrect.

**Security limitation:** this shared-token mechanism is intended for controlled
assessment/local use. It is not role-based administrative authorization.
Never expose the deposit token to a browser frontend or ordinary users.
Before production use, restrict deposits to an authorized administrative role
or a trusted server-to-server process.

### Transaction responses and errors

Successful transaction requests return a created transaction response.
The exact response body is defined by the controller.

The API uses JSON error responses. Relevant status codes include:

| HTTP status | Meaning |
| --- | --- |
| `200 OK` | Successful read, login, or logout operation |
| `201 Created` | Transaction created |
| `401 Unauthorized` | Missing or invalid authentication |
| `403 Forbidden` | Deposit authorization failed |
| `404 Not Found` | Requested wallet or resource does not exist |
| `409 Conflict` | An idempotency reference was reused with different transaction details |
| `422 Unprocessable Entity` | Validation or business rule rejected the request |

An example error shape is:

```json
{
  "error": {
    "code": "insufficient_balance",
    "message": "Insufficient balance."
  }
}
```

### Idempotency references

A transaction can include an optional `reference`.

- Repeating the same operation with the same reference and matching details
  returns the previously created transaction instead of applying it again.
- Reusing a reference with different transaction details returns a conflict.
- Callers should generate a unique reference for each intended operation and
  retain it when retrying that operation.

## Wallet and ledger design

### Polymorphic wallet ownership

`Wallet` belongs to an owner polymorphically. `User`, `Team`, and `Stock` each
have one wallet.

The wallet table stores:

- `owner_type`
- `owner_id`

A unique database index on `(owner_type, owner_id)` enforces one wallet per
owner. The application also creates wallets for newly created owners.

A migration backfills wallets for existing owners that do not yet have one.
That backfill is additive and its migration rollback is intentionally
irreversible because the migration cannot identify which wallets it created.

### Transaction ledger and STI

`WalletTransaction` uses Single Table Inheritance (STI). The transaction types
share one table:

- `Credit`
- `Debit`
- `Transfer`

The ledger records the source wallet, target wallet, amount, type, reference,
and timestamps.

### Balance calculation

Wallet balance is derived from ledger records:

```text
balance = sum(incoming transaction amounts)
          - sum(outgoing transaction amounts)
```

There is no independently writable wallet balance field. This makes the
transaction ledger the source of truth for balances.

### Service objects and database transactions

Money operations are implemented as service objects:

- `WalletOperations::Deposit`
- `WalletOperations::Withdraw`
- `WalletOperations::Transfer`

Operations execute inside database transactions and lock affected wallet
rows. Transfers lock wallets in a consistent ID order to reduce deadlock risk.
Idempotency references help prevent duplicate processing when callers retry a
request.

### Database integrity

Migrations add database constraints for:

- Positive transaction amounts.
- Valid source/target wallet combinations for `Credit`, `Debit`, and `Transfer`.
- Different source and target wallets for transfers.
- Case-insensitive unique user email addresses.

Review existing data and back up the database before applying schema changes
to any environment containing valuable data. The owner relationship is
polymorphic and therefore is not enforced by a conventional foreign key to
each possible owner table.

## LatestStockPrice library

The project includes a Ruby library under `lib/` with this public interface:

```ruby
LatestStockPrice.price("AAPL")
LatestStockPrice.prices(["AAPL", "MSFT"])
LatestStockPrice.price_all
```

The library contains a configurable client, configuration handling, and
library-specific errors. It uses the Ruby HTTP client implementation in the
project and sends RapidAPI authentication headers.

### Configuration

Configure the following environment variables using the exact values from
the selected RapidAPI provider documentation:

| Variable | Description |
| --- | --- |
| `RAPIDAPI_KEY` | RapidAPI subscription key |
| `RAPIDAPI_HOST` | RapidAPI host header value |
| `RAPIDAPI_BASE_URL` | HTTPS base URL for the provider |
| `RAPIDAPI_PRICE_PATH` | Provider path for a single-symbol price request |
| `RAPIDAPI_PRICE_SYMBOL_PARAM` | Query parameter name for a single symbol |
| `RAPIDAPI_PRICES_PATH` | Provider path for a multiple-symbol request |
| `RAPIDAPI_PRICES_SYMBOLS_PARAM` | Query parameter name for multiple symbols |
| `RAPIDAPI_PRICES_SEPARATOR` | Provider-required separator/encoding for multiple symbols |
| `RAPIDAPI_PRICE_ALL_PATH` | Provider path for the all-prices request |

The current client is designed around HTTP GET requests. The exact route paths,
parameter names, multi-symbol encoding, and response schema must be confirmed
against the selected RapidAPI endpoint documentation before live integration
is considered complete.

The assessment identifies the Latest Stock Price API on RapidAPI, but the
provider-specific route and response details have not yet been verified in
this project. The library intentionally does not invent those details.
Missing required configuration raises a
`LatestStockPrice::Errors::ConfigurationError`.

Do not commit RapidAPI keys or other credentials. Use environment variables
or a secrets manager.

### Library tests

The RSpec suite tests the library with mocked HTTP responses, including
configuration validation and error handling. Mocked tests do not prove that
the live RapidAPI subscription, endpoint paths, parameters, or response schema
are configured correctly. Perform a provider-backed integration check after
configuring valid credentials and confirmed endpoint details.

## Running tests and code checks

Run the full RSpec suite:

```powershell
bundle exec rspec
```

For descriptive output:

```powershell
bundle exec rspec --format documentation
```

Check Zeitwerk eager loading:

```powershell
bundle exec rails zeitwerk:check
```

If RuboCop and Brakeman are included in the installed bundle, run:

```powershell
bundle exec rubocop
bundle exec brakeman
```

The RSpec suite covers model validations, wallet balance calculations,
transaction services, session authentication, API authorization, concurrency
behavior, and the `LatestStockPrice` library.

## Postman testing

A Postman collection can be used to manually test the HTTP API. Recommended
requests:

1. `POST /login`
2. `GET /api/wallet`
3. `GET /api/wallet/transactions`
4. `POST /api/wallet/transactions` with `operation: withdraw`
5. `POST /api/wallet/transactions` with `operation: transfer`
6. `POST /api/wallet/transactions` with `operation: deposit` and the required
   deposit header
7. `DELETE /logout`
8. Repeat an authenticated request after logout and verify it is rejected.

Use two provisioned development users to test transfers between wallets.
Keep the session cookie from login and send it with authenticated requests.
Test unauthenticated access, insufficient balance, invalid amounts, invalid
recipients, and idempotency-reference reuse.

If exporting a Postman collection or environment for sharing, remove passwords,
session cookies, deposit tokens, RapidAPI keys, and any other secrets. Use
placeholder values for secrets in shared examples.

## Security notes

- Never commit `.env` files, `config/master.key`, database passwords, session
  secrets, RapidAPI keys, deposit tokens, or real user credentials.
- Do not expose `WALLET_DEPOSIT_TOKEN` to a frontend or ordinary users.
- Use HTTPS and a secrets manager in deployed environments.
- Review CSRF/origin protections for browser clients using cookie-based
  authentication.
- Provision users through an authorized process; public signup is intentionally
  not included.
- Back up data and review migration impact before applying migrations to
  production or any database containing important records.
- The assessment implementation should receive a deployment-specific security
  review before production use.

## Known limitations and follow-up work

1. **RapidAPI provider verification:** confirm the provider's HTTP method,
   endpoint paths, parameter names, multi-symbol format, and response schema.
   Then run an integration test against the live provider.
2. **Deposit authorization:** replace the shared-token assessment mechanism
   with role-based administrative authorization or a trusted internal
   server-to-server flow before production.
3. **Production migration review:** verify existing owner records, transaction
   integrity, and case-insensitive email uniqueness in the target database.
   Back up the database before applying migrations. The wallet backfill
   migration is irreversible.
4. **Browser security review:** verify CSRF/origin behavior and cookie settings
   for the actual deployment topology.
5. **Postman artifacts:** export and review a Postman collection/environment
   before sharing. Ensure exported files contain no credentials or session
   cookies.

## License

No license has been specified for this assessment project. Contact the
repository owner before reusing or distributing the source code.
