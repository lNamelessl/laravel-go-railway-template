package migrations

import (
	"context"

	"go.laravel.com/schema"
)

func createDemoRunsTable(ctx context.Context) error {
	return schema.Create(ctx, "demo_runs", func(table *schema.Blueprint) {
		table.ID()
		table.String("task")
		table.Timestamps()
	})
}
