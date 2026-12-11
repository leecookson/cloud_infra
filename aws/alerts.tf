# Account-wide alert channel and cost controls.
#
# The "Owner" topic predates this file (it was created in the console) and is adopted rather than
# replaced, so its confirmed email subscription keeps working. The subscription itself is
# deliberately not managed here: its endpoint is a personal email address, which this public repo
# must not contain. Projects publish their CloudWatch alarms to this topic by reading its ARN from
# SSM, so no project needs to know who receives the alerts.
#
# Also unmanaged, and left as they are: the console-created Cost Anomaly Detection monitor
# ("Total Cost") and its daily email subscription.

data "aws_caller_identity" "alerts" {}

resource "aws_sns_topic" "owner" {
  name         = "Owner"
  display_name = "Me"
  tags         = var.default_tags
}

resource "aws_sns_topic_policy" "owner" {
  arn = aws_sns_topic.owner.arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        # The policy AWS creates by default: anything in this account may use the topic, which
        # covers CloudWatch alarms.
        Sid       = "AccountUse"
        Effect    = "Allow"
        Principal = { AWS = "*" }
        Action = [
          "SNS:GetTopicAttributes",
          "SNS:SetTopicAttributes",
          "SNS:AddPermission",
          "SNS:RemovePermission",
          "SNS:DeleteTopic",
          "SNS:Subscribe",
          "SNS:ListSubscriptionsByTopic",
          "SNS:Publish",
          "SNS:Receive",
        ]
        Resource  = aws_sns_topic.owner.arn
        Condition = { StringEquals = { "AWS:SourceOwner" = data.aws_caller_identity.alerts.account_id } }
      },
      {
        # Budgets publishes as a service principal, which the statement above does not match.
        Sid       = "BudgetsPublish"
        Effect    = "Allow"
        Principal = { Service = "budgets.amazonaws.com" }
        Action    = "SNS:Publish"
        Resource  = aws_sns_topic.owner.arn
        Condition = { StringEquals = { "aws:SourceAccount" = data.aws_caller_identity.alerts.account_id } }
      },
    ]
  })
}

resource "aws_ssm_parameter" "alerts_topic_arn" {
  name  = "/cloud_infra/alerts/topic_arn"
  type  = "String"
  value = aws_sns_topic.owner.arn
  tags  = var.default_tags
}

# Lets Budgets and Cost Explorer filter spend by the Project tag that project repos apply. Spend is
# attributed only from activation onward; earlier spend is not back-filled.
resource "aws_ce_cost_allocation_tag" "project" {
  tag_key = "Project"
  status  = "Active"
}

locals {
  budget_alerts = {
    # Forecast first, so there is time to act before the month ends; then actual spend.
    forecast_100 = { type = "FORECASTED", threshold = 100 }
    actual_80    = { type = "ACTUAL", threshold = 80 }
    actual_100   = { type = "ACTUAL", threshold = 100 }
  }
}

resource "aws_budgets_budget" "account" {
  name         = "account-monthly"
  budget_type  = "COST"
  limit_amount = tostring(var.account_monthly_budget_usd)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  dynamic "notification" {
    for_each = local.budget_alerts
    content {
      notification_type         = notification.value.type
      comparison_operator       = "GREATER_THAN"
      threshold                 = notification.value.threshold
      threshold_type            = "PERCENTAGE"
      subscriber_sns_topic_arns = [aws_sns_topic.owner.arn]
    }
  }

  depends_on = [aws_sns_topic_policy.owner]
}

resource "aws_budgets_budget" "project" {
  for_each = var.project_monthly_budgets_usd

  name         = "project-${each.key}-monthly"
  budget_type  = "COST"
  limit_amount = tostring(each.value)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  cost_filter {
    name = "TagKeyValue"
    # Cost Explorer's tag filter syntax: user:<key>$<value>.
    values = [format("user:Project$%s", each.key)]
  }

  dynamic "notification" {
    for_each = local.budget_alerts
    content {
      notification_type         = notification.value.type
      comparison_operator       = "GREATER_THAN"
      threshold                 = notification.value.threshold
      threshold_type            = "PERCENTAGE"
      subscriber_sns_topic_arns = [aws_sns_topic.owner.arn]
    }
  }

  depends_on = [aws_sns_topic_policy.owner, aws_ce_cost_allocation_tag.project]
}

# Billing alarm on the month-to-date estimate, created in the console before the budgets above and
# kept as a second, independent signal: it fires on actual charges as soon as they cross the line,
# while the budgets also warn on forecast. The threshold tracks the account budget.
resource "aws_cloudwatch_metric_alarm" "spend" {
  alarm_name  = "Spend"
  namespace   = "AWS/Billing"
  metric_name = "EstimatedCharges"
  dimensions  = { Currency = "USD" }

  statistic           = "Maximum"
  period              = 21600
  evaluation_periods  = 1
  comparison_operator = "GreaterThanThreshold"
  threshold           = var.account_monthly_budget_usd

  alarm_actions = [aws_sns_topic.owner.arn]
  tags          = var.default_tags
}
