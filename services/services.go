package services

import (
	"context"

	laravel "go.laravel.com"
	"go.laravel.com/config"
)

type Services struct {
	Starter Starter
}

// Starter holds the settings of the Railway starter's demo.
type Starter struct {
	// Demo turns the scheduled demo job on. It is read from STARTER_DEMO and
	// is on unless the variable is false.
	Demo bool
}

func New(env *config.Env, app *laravel.App) Services {
	return Services{
		Starter: Starter{
			Demo: env.Bool("STARTER_DEMO", true),
		},
	}
}

func From(ctx context.Context) *Services {
	return laravel.ServicesOf[*Services](ctx)
}
