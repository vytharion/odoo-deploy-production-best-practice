from odoo import fields, models


class ResConfigSettings(models.TransientModel):
    _inherit = "res.config.settings"

    prod_monitor_enabled = fields.Boolean(
        string="Enable /metrics endpoint",
        config_parameter="prod_monitor.enabled",
        help="When enabled, /metrics returns Prometheus-format text. Restrict IP at nginx.",
    )
    prod_monitor_models = fields.Char(
        string="Allowlisted models",
        config_parameter="prod_monitor.models",
        help="Comma-separated technical names. Example: res.partner,sale.order,account.move",
    )
