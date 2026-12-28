# Local language model

Serves a language model on the machine itself on hosts with `launcher-os.localLlm.enable`.

The server is llama.cpp, using the GPU through Vulkan. Applications reach it at `localhost:8082`, with an OpenAI-compatible interface. The model files are not part of the system: they are expected in `~/models/qwen4-35b-a3b`.

## Requirements

### Requirement: Model server on demand

The system SHALL start the model server when a local application first connects to it, and SHALL stop it after 15 minutes without a connection, to free the GPU's memory.

#### Scenario: First request

- **Given** a logged-in user and a model server that is not running
- **When** an application sends a request
- **Then** the server starts and answers it

#### Scenario: Idle

- **Given** a running model server that no application is connected to
- **When** 15 minutes pass
- **Then** it stops, and the next request starts it again
