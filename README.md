# GUYSUCO Applied Project

## PIMS database

The MySQL 8.0.16+ schema in [`backend/schema.sql`](backend/schema.sql) provides:

- Projects with editable details, status, and start/end timeline dates.
- Tasks attached to projects, with status, priority, and scheduling dates.
- Comments attached to a project and optionally to one of its tasks.
- Spare parts with quantity adjustments recorded in an inventory transaction
  history. Transactions update the current quantity and cannot reduce it below
  zero.
- Machinery records and a status-report history. Each new report updates the
  machinery's current status.
- A `low_stock_spare_parts` view for parts at or below their minimum quantity.

From the repository root in Windows Command Prompt, run:

```cmd
mysql -u root -p < backend\schema.sql
```

The script creates and selects the `pims` database. MySQL 8.0.16 or later is
required for enforced `CHECK` constraints.
