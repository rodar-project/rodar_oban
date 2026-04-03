defmodule Rodar.Oban.TaskHandler do
  @moduledoc """
  A `Rodar.TaskHandler` implementation that enqueues work as Oban jobs.

  Instead of executing the task synchronously, this handler serializes the
  element and process context and schedules an `Oban.TaskWorker` job. The
  BPMN process waits for the job to complete (via a completion signal) rather
  than blocking the execution engine.

  The actual handler module is resolved from the element's `:oban_handler`
  attribute. This must be set explicitly — there is no default fallback.

  ## Example

  Register this handler for a specific task ID in the TaskRegistry, then
  set the `:oban_handler` attribute to the module that performs the real work:

      Rodar.TaskRegistry.register("Task_SendEmail", Rodar.Oban.TaskHandler)

  The BPMN element must include an `:oban_handler` attribute pointing to the
  module that implements the actual task logic (as a `Rodar.TaskHandler`).
  """

  @behaviour Rodar.TaskHandler

  @impl true
  def token_in(element, context) do
    handler = get_handler(element)
    process_id = get_process_id(context)
    encoded_element = encode_term(element)

    {:ok, _job} =
      %{
        handler: to_string(handler),
        element: encoded_element,
        process_id: process_id
      }
      |> Rodar.Oban.TaskWorker.new()
      |> Oban.insert()

    {:ok, context}
  end

  defp get_handler(element) do
    case element do
      {_type, %{oban_handler: handler}} when not is_nil(handler) ->
        handler

      _ ->
        raise ArgumentError,
              "Rodar.Oban.TaskHandler requires an :oban_handler attribute on the BPMN element. " <>
                "Set it via handler_map or element attrs to the module that performs the actual work."
    end
  end

  defp get_process_id(context) when is_pid(context) do
    case Registry.keys(Rodar.ProcessRegistry, context) do
      [id | _] -> id
      [] -> :erlang.pid_to_list(context) |> List.to_string()
    end
  end

  defp encode_term(term) do
    term
    |> :erlang.term_to_binary()
    |> Base.encode64()
  end
end
