defmodule Rodar.Oban.TaskHandlerTest do
  use ExUnit.Case, async: false

  alias Rodar.Oban.TaskHandler

  setup do
    case Registry.start_link(keys: :unique, name: Rodar.ProcessRegistry) do
      {:ok, _} -> :ok
      {:error, {:already_started, _}} -> :ok
    end

    :ok
  end

  describe "token_in/2 — handler resolution" do
    test "raises when element lacks :oban_handler attribute" do
      element = {:bpmn_activity_task_service, %{id: "Task_NoHandler"}}

      assert_raise ArgumentError, ~r/requires an :oban_handler attribute/, fn ->
        TaskHandler.token_in(element, self())
      end
    end

    test "raises when :oban_handler is nil" do
      element = {:bpmn_activity_task_service, %{id: "Task_Bare", oban_handler: nil}}

      assert_raise ArgumentError, ~r/requires an :oban_handler attribute/, fn ->
        TaskHandler.token_in(element, self())
      end
    end

    test "raises for single-element tuple (non-BPMN shape)" do
      assert_raise ArgumentError, ~r/requires an :oban_handler attribute/, fn ->
        TaskHandler.token_in({:unexpected_format}, self())
      end
    end
  end

  # Note: Testing token_in/2 with a valid :oban_handler requires a running Oban
  # instance backed by an Ecto repo. This is verified in integration tests within
  # the host application, not in the library's unit tests.
end
