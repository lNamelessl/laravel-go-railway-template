package commands

import (
	"context"

	"go.laravel.com/schedule"

	"app/jobs"
	"app/services"
)

func Schedule(ctx context.Context, s *schedule.Schedule) {
	s.Command("inspire").Hourly()

	// While the starter's demo is on, queue a job every minute. A worker
	// records each run, which shows the scheduler and the queue are wired.
	if services.From(ctx).Starter.Demo {
		s.Job(jobs.RecordDemoRun{Task: "starter-demo"}).EveryMinute().OnOneRunner()
	}
}
