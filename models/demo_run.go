package models

import "time"

// DemoRun is one run of the starter's demo job. The scheduler enqueues the job
// every minute and a queue worker writes a row, which proves both are wired.
type DemoRun struct {
	ID        int64     `json:"id"`
	Task      string    `json:"task"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
}
