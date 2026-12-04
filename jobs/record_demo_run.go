package jobs

import (
	"context"
	"time"

	"go.laravel.com/model"

	"app/models"
)

// RecordDemoRun stores a row that proves the scheduler enqueued a job and a
// worker processed it. The scheduler queues it every minute while the starter's
// demo is on (STARTER_DEMO).
type RecordDemoRun struct {
	Task string
}

func (j RecordDemoRun) Handle(ctx context.Context) error {
	run := models.DemoRun{Task: j.Task}
	if err := model.Create(ctx, &run); err != nil {
		return err
	}

	// A row a minute adds up, so keep only the last seven days of runs.
	_, err := model.Query[models.DemoRun]().WhereLt("created_at", time.Now().Add(-7*24*time.Hour)).Delete(ctx)

	return err
}
