import logging

from odoo import http
from odoo.http import request

_logger = logging.getLogger(__name__)


class MetricsController(http.Controller):
    """Prometheus-format /metrics endpoint.

    Guarded by ir.config_parameter `prod_monitor.enabled` (default: False).
    Restrict network access to Prometheus itself via nginx `allow`/`deny`.
    """

    @http.route(
        "/metrics",
        type="http",
        auth="public",
        methods=["GET"],
        csrf=False,
        save_session=False,
    )
    def metrics(self):
        ICP = request.env["ir.config_parameter"].sudo()
        if ICP.get_param("prod_monitor.enabled", "False") != "True":
            return request.make_response("disabled\n", [("Content-Type", "text/plain")], status=404)

        allowed_models = (ICP.get_param("prod_monitor.models", "") or "").split(",")
        allowed_models = [m.strip() for m in allowed_models if m.strip()]

        lines = []
        lines.append("# HELP odoo_up Odoo instance is responding to /metrics")
        lines.append("# TYPE odoo_up gauge")
        lines.append("odoo_up 1")

        for model_name in allowed_models:
            try:
                model = request.env[model_name].sudo()
                count = model.search_count([])
            except (KeyError, ValueError) as exc:
                _logger.warning("prod_monitor: skip model %s: %s", model_name, exc)
                continue
            metric = "odoo_model_row_count"
            lines.append(f'# HELP {metric} Total rows for allowlisted model')
            lines.append(f"# TYPE {metric} gauge")
            lines.append(f'{metric}{{model="{model_name}"}} {count}')

        body = "\n".join(lines) + "\n"
        return request.make_response(body, [("Content-Type", "text/plain; version=0.0.4")])
