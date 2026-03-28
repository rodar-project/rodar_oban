defmodule RodarOban do
  @moduledoc """
  Durable timer scheduling and retryable task execution for the Rodar BPMN engine via Oban.

  ## Setup

  Add to your supervision tree:

      children = [
        {Oban, Application.fetch_env!(:your_app, Oban)}
      ]

  Configure in `config/config.exs`:

      config :your_app, Oban,
        repo: YourApp.Repo,
        queues: [rodar_timers: 10, rodar_tasks: 5]

      config :rodar, :timer_scheduler, Rodar.Oban.Scheduler

  ## Queues

  - `:rodar_timers` — timer_fired and timer_cycle_fired jobs
  - `:rodar_tasks` — retryable service task jobs
  """

  @doc """
  Returns the list of Oban workers provided by this package.
  """
  def workers do
    [Rodar.Oban.TimerWorker, Rodar.Oban.TaskWorker]
  end
end
