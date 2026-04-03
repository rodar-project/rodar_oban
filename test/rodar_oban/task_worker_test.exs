defmodule Rodar.Oban.TaskWorkerTest do
  use ExUnit.Case, async: false

  alias Rodar.Oban.TaskWorker

  setup do
    case Registry.start_link(keys: :unique, name: Rodar.ProcessRegistry) do
      {:ok, _} -> :ok
      {:error, {:already_started, _}} -> :ok
    end

    :ok
  end

  describe "perform/1" do
    test "executes handler and returns :ok on success" do
      process_id = "task-worker-test-#{:rand.uniform(10_000)}"
      Registry.register(Rodar.ProcessRegistry, process_id, nil)

      element = {:bpmn_activity_task_service, %{id: "Task_1", outgoing: ["flow_1"]}}
      encoded_element = element |> :erlang.term_to_binary() |> Base.encode64()

      # Use to_string to get proper "Elixir.Module.Name" format
      handler_str = to_string(__MODULE__.SuccessHandler)

      job = %Oban.Job{
        args: %{
          "handler" => handler_str,
          "element" => encoded_element,
          "process_id" => process_id
        }
      }

      assert :ok = TaskWorker.perform(job)
      assert_receive {:handler_called, {:bpmn_activity_task_service, %{id: "Task_1"}}}, 100
    end

    test "returns error when handler fails" do
      process_id = "task-worker-fail-#{:rand.uniform(10_000)}"
      Registry.register(Rodar.ProcessRegistry, process_id, nil)

      element = {:bpmn_activity_task_service, %{id: "Task_Fail"}}
      encoded_element = element |> :erlang.term_to_binary() |> Base.encode64()
      handler_str = to_string(__MODULE__.ErrorHandler)

      job = %Oban.Job{
        args: %{
          "handler" => handler_str,
          "element" => encoded_element,
          "process_id" => process_id
        }
      }

      assert {:error, "external service unavailable"} = TaskWorker.perform(job)
    end

    test "returns error when process not found" do
      element = {:bpmn_activity_task_service, %{id: "Task_1"}}
      encoded_element = element |> :erlang.term_to_binary() |> Base.encode64()
      handler_str = to_string(__MODULE__.SuccessHandler)

      job = %Oban.Job{
        args: %{
          "handler" => handler_str,
          "element" => encoded_element,
          "process_id" => "nonexistent-#{:rand.uniform(100_000)}"
        }
      }

      assert {:error, _reason} = TaskWorker.perform(job)
    end
  end

  # Test handler modules

  defmodule SuccessHandler do
    @behaviour Rodar.TaskHandler

    @impl true
    def token_in(element, _context) do
      send(self(), {:handler_called, element})
      {:ok, :done}
    end
  end

  defmodule ErrorHandler do
    @behaviour Rodar.TaskHandler

    @impl true
    def token_in(_element, _context) do
      {:error, "external service unavailable"}
    end
  end
end
