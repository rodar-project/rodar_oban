defmodule Rodar.Oban.TimerWorkerTest do
  use ExUnit.Case, async: false

  alias Rodar.Oban.{Scheduler, TimerWorker}

  setup do
    # Start registry if not already running
    case Registry.start_link(keys: :unique, name: Rodar.ProcessRegistry) do
      {:ok, _} -> :ok
      {:error, {:already_started, _}} -> :ok
    end
    :ok
  end

  describe "perform/1" do
    test "delivers message to registered process" do
      process_id = "test-proc-#{:rand.uniform(10_000)}"
      Registry.register(Rodar.ProcessRegistry, process_id, nil)

      message = {:timer_fired, "node1", ["flow_out"]}
      encoded = Scheduler.encode_message(message)

      job = %Oban.Job{args: %{"process_id" => process_id, "message" => encoded}}
      assert :ok = TimerWorker.perform(job)

      assert_receive {:timer_fired, "node1", ["flow_out"]}, 100
    end

    test "returns error when process not found" do
      message = {:timer_fired, "node1", []}
      encoded = Scheduler.encode_message(message)

      job = %Oban.Job{args: %{"process_id" => "nonexistent-proc-#{:rand.uniform(100_000)}", "message" => encoded}}
      assert {:error, _reason} = TimerWorker.perform(job)
    end
  end
end
