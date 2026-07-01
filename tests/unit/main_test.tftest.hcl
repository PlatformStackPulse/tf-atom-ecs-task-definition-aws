# Unit Tests — tf-atom-ecs-task-definition-aws
#
# These tests use a mock AWS provider — no real AWS calls are made.
# Run with:  terraform test -test-directory=tests/unit
# Verbose:   terraform test -test-directory=tests/unit -verbose
#
# Assertions target plan-KNOWN values only (the tf-label `id`, resource
# count, and input pass-throughs). Computed attributes such as `arn` and
# `revision` are unknown under a mock provider and are NOT asserted on.

mock_provider "aws" {}

variables {
  # tf-label identity — yields id = "eg-test-thing"
  namespace = "eg"
  stage     = "test"
  name      = "thing"

  # Module-specific required input
  container_definitions = jsonencode([
    {
      name      = "app"
      image     = "public.ecr.aws/nginx/nginx:latest"
      essential = true
      portMappings = [
        {
          containerPort = 80
          hostPort      = 80
          protocol      = "tcp"
        }
      ]
    }
  ])

  execution_role_arn = "arn:aws:iam::123456789012:role/eg-test-thing-exec"
  task_role_arn      = "arn:aws:iam::123456789012:role/eg-test-thing-task"
}

# ---------------------------------------------------------------------------
# Test: module creates the task definition when enabled (default)
# ---------------------------------------------------------------------------
run "creates_when_enabled" {
  command = plan

  assert {
    condition     = length(aws_ecs_task_definition.this) == 1
    error_message = "Exactly one aws_ecs_task_definition should be planned when enabled."
  }

  assert {
    condition     = aws_ecs_task_definition.this[0].family == "eg-test-thing"
    error_message = "Task definition family must equal the tf-label id 'eg-test-thing'."
  }

  assert {
    condition     = output.family == "eg-test-thing"
    error_message = "family output must equal the tf-label id 'eg-test-thing'."
  }

  assert {
    condition     = aws_ecs_task_definition.this[0].network_mode == "awsvpc"
    error_message = "network_mode should default to 'awsvpc'."
  }
}

# ---------------------------------------------------------------------------
# Test: module creates nothing when disabled
# ---------------------------------------------------------------------------
run "disabled_creates_nothing" {
  command = plan

  variables {
    enabled = false
  }

  assert {
    condition     = length(aws_ecs_task_definition.this) == 0
    error_message = "No task definition should be planned when enabled = false."
  }

  assert {
    condition     = output.arn == null
    error_message = "arn output must be null when the module is disabled."
  }
}
