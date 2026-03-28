defmodule Rodar.Oban.TimerWorker do
  @moduledoc """
  Oban worker that delivers timer messages to BPMN process contexts.

  Handles both `:timer_fired` and `:timer_cycle_fired` messages by
  deserializing the encoded BEAM term and delivering it to the context PID
  found via `Rodar.ProcessRegistry`.

  If the context process is not found, returns `{:error, reason}` so Oban
  retries with backoff — useful when the process is mid-rehydration.
  """

  use Oban.Worker, queue: :rodar_timers, max_attempts: 3

  @impl true
  def perform(%Oban.Job{args: %{"process_id" => process_id, "message" => encoded}}) do
    message = Rodar.Oban.Scheduler.decode_message(encoded)

    case find_context(process_id) do
      {:ok, pid} ->
        send(pid, message)
        :ok

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp find_context(process_id) do
    case Registry.lookup(Rodar.ProcessRegistry, process_id) do
      [{pid, _}] -> {:ok, pid}
      [] -> {:error, "process not found: #{process_id}"}
    end
  end
end
