defmodule Rodar.Oban.TaskWorker do
  @moduledoc """
  Oban worker for retryable BPMN service task execution.

  Wraps task handler execution so failed external calls (HTTP, MCP, etc.)
  are retried with exponential backoff before propagating to BPMN error paths.

  ## Usage

  Set the `oban:handler` attribute on BPMN service tasks:

      <serviceTask id="task1" name="Call API">
        <extensionElements>
          <oban:config handler="MyApp.ApiTaskHandler" />
        </extensionElements>
      </serviceTask>
  """

  use Oban.Worker,
    queue: :rodar_tasks,
    max_attempts: 5

  @impl true
  def perform(%Oban.Job{args: %{"handler" => handler_mod, "element" => encoded_element, "process_id" => process_id}}) do
    handler = String.to_existing_atom(handler_mod)
    element = decode_term(encoded_element)

    case find_context(process_id) do
      {:ok, pid} ->
        case handler.token_in(element, pid) do
          {:ok, _} -> :ok
          {:error, reason} -> {:error, reason}
        end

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

  defp decode_term(encoded) do
    encoded
    |> Base.decode64!()
    |> :erlang.binary_to_term()
  end
end
