# rodar_oban

Durable timer scheduling and retryable task execution for the [Rodar](https://github.com/rodar-project/rodar) BPMN 2.0 engine, powered by [Oban](https://hexdocs.pm/oban).

## Why

The Rodar core engine uses `Process.send_after` for timers — fast and simple, but ephemeral. A 24-hour timer vanishes if the node restarts. `rodar_oban` replaces in-memory timers with Postgres-backed Oban jobs that survive restarts, crashes, and deployments.

## Features

- **Durable timers** — `Process.send_after` replaced with Oban jobs persisted to Postgres
- **Retryable service tasks** — failed external calls retry with backoff before triggering BPMN error paths
- **Inspectable** — pending timers are queryable via `Oban.Job`
- **Cancellable** — timers can be cancelled even after the scheduler process restarts

## Setup

```elixir
# mix.exs
{:rodar_oban, "~> 0.1"}
```

```elixir
# config/config.exs
config :your_app, Oban,
  repo: YourApp.Repo,
  queues: [rodar_timers: 10, rodar_tasks: 5]

# Swap the timer backend
config :rodar, :timer_scheduler, Rodar.Oban.Scheduler
```

Add Oban to your supervision tree:

```elixir
children = [
  YourApp.Repo,
  {Oban, Application.fetch_env!(:your_app, Oban)}
]
```

Run Oban migrations (see Oban docs for `Oban.Migrations`).

## How It Works

`Rodar.Oban.Scheduler` implements the `Rodar.Event.Timer.Scheduler` behaviour from the core. When `schedule/3` is called, it:

1. Encodes the BPMN message (supports atoms, tuples, any BEAM term) via `term_to_binary/Base64`
2. Inserts an Oban job with `scheduled_at` set to `now + delay_ms`
3. Returns the Oban job ID (used for cancellation)

When the job fires, `Rodar.Oban.TimerWorker` looks up the target process via `Rodar.ProcessRegistry` and delivers the message. If the process isn't found (e.g., mid-rehydration), Oban retries with backoff.

## License

MIT
