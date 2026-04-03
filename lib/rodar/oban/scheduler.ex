defmodule Rodar.Oban.Scheduler do
  @moduledoc """
  Oban-backed implementation of `Rodar.Event.Timer.Scheduler`.

  Persists timers as Oban jobs so they survive node restarts.

  ## Configuration

      config :rodar, :timer_scheduler, Rodar.Oban.Scheduler

  The `cancel/1` function expects an Oban job id (integer), which is the
  return value of `schedule/3`.
  """

  @behaviour Rodar.Event.Timer.Scheduler

  @impl true
  @spec schedule(pid(), term(), non_neg_integer()) :: integer()
  def schedule(pid, message, delay_ms) do
    process_id = pid_to_process_id(pid)
    encoded = encode_message(message)
    scheduled_at = DateTime.add(DateTime.utc_now(), delay_ms, :millisecond)

    {:ok, job} =
      %{process_id: process_id, message: encoded}
      |> Rodar.Oban.TimerWorker.new(scheduled_at: scheduled_at)
      |> Oban.insert()

    job.id
  end

  @impl true
  @spec cancel(integer() | term()) :: :ok
  def cancel(job_id) when is_integer(job_id) do
    Oban.cancel_job(job_id)
    :ok
  end

  def cancel(_), do: :ok

  @doc false
  def encode_message(message) do
    message
    |> :erlang.term_to_binary()
    |> Base.encode64()
  end

  @doc false
  def decode_message(encoded) do
    encoded
    |> Base.decode64!()
    |> :erlang.binary_to_term()
  end

  defp pid_to_process_id(pid) do
    # Look up the process id from the registry (reverse lookup)
    case Registry.keys(Rodar.ProcessRegistry, pid) do
      [process_id | _] -> process_id
      [] -> :erlang.pid_to_list(pid) |> List.to_string()
    end
  end
end
