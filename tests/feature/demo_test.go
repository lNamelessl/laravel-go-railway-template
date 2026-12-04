package feature_test

import (
	"testing"

	"go.laravel.com/db"

	"app/jobs"
	"app/tests"
)

func TestTheDemoJobRecordsThatItRan(t *testing.T) {
	client := tests.New(t)

	client.Attempt(jobs.RecordDemoRun{Task: "starter-demo"}).AssertSucceeded()

	client.AssertDatabaseHas("demo_runs", db.Values{"task": "starter-demo"})
}
