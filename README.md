# Smart Inventory System

A Rails marketplace with inventory management. Customers discover goods and services, place orders and request bookings. Merchants manage listings, stock and fulfillment. Staff manage locations, suppliers, access and moderation.

## Manuals

| Start here | What it covers |
|---|---|
| [User manual](docs/user_guide.md) | Registration, shopping, selling, stock, administration and help |
| [Developer manual](docs/developer_guide.md) | Setup, request flow, maintenance, failure diagnosis and tests |
| [AI coding agent instructions](AGENTS.md) | Repository conventions, change checklist and verification |
| [Feature and documentation audit](docs/feature_inventory.md) | What works, known gaps and older documents |
| [Demo logins](docs/demo_user_matrix.md) and [walkthroughs](docs/manual_test_scripts.md) | Local practice and regression checks |

## Smart Business Suite baseline

The immediate release is [ten basic functional modules](docs/suite_mvp_plan.md) across Smart Inventory, Smart Property and Smart Patient. The [traceability matrix](docs/mvp_traceability.csv) retains the original requirements and defers advanced work to the post-MVP backlog. See [running the three applications](docs/developer_guide.md#run-the-three-basic-applications) and the user manual for the working baseline.

## Run locally

From the repository root with Ruby 3.4.4, Bundler 2.6.7 and native build tools installed, run the following against a local development database. See the [Windows instructions](docs/developer_guide.md#local-development) for this checkout.

```sh
bundle install
ruby bin/rails db:prepare
ruby bin/rails server -b 127.0.0.1 -p 3000
```

Open [the marketplace](http://127.0.0.1:3000/) and [health check](http://127.0.0.1:3000/up). A fresh database includes demo accounts. Keep it local. Checkout supports manual payment records. Live card processing is unfinished.

Use the [current documentation](docs/) for day-to-day work. The [archive](docs/archive/) contains older designs, plans, audits and release reports. Check [routes](config/routes.rb), [schema](db/schema.rb) and [request specs](spec/requests) before relying on an older claim.


## Smart Inventory restoration

Inventory again opens its public marketplace by default. Customer shopping, explicit business workspace switching, role-specific operations, current stock/fulfillment engines and safely restored procurement/history workflows are documented in the [Inventory completion register](docs/inventory_completion_register.md). Start with `ruby bin/suite inventory db:migrate`, then `ruby bin/suite inventory` (port 3000). Patient and Property feature expansion is sequential and requires a separate approval after each application gate.
