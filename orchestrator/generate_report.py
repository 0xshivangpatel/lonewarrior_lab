#!/usr/bin/env python3
"""
Lone Warrior Lab - Report Generator
Analyzes scenario results and generates comprehensive reports
"""

import json
import argparse
import sys
from pathlib import Path
from datetime import datetime
from typing import Dict, List, Any


class ReportGenerator:
    """Generates performance reports for LoneWarrior scenarios"""

    def __init__(self, scenario_name: str, run_dir: Path):
        self.scenario_name = scenario_name
        self.run_dir = run_dir

        # Load data
        self.timeline = self._load_json('timeline.json')
        self.detections = self._load_json('detections.json')
        self.actions = self._load_json('actions.json')
        self.attack_timeline = self._load_json('attack_timeline.json')
        self.status = self._load_json('status.json')

    def _load_json(self, filename: str) -> Any:
        """Load JSON file from run directory"""
        filepath = self.run_dir / filename
        if not filepath.exists():
            return [] if filename.endswith('s.json') else {}

        try:
            with open(filepath) as f:
                return json.load(f)
        except json.JSONDecodeError:
            return [] if filename.endswith('s.json') else {}

    def calculate_metrics(self) -> Dict[str, Any]:
        """Calculate performance metrics"""

        # Attack stages from attack timeline
        attack_stages = len(self.attack_timeline) if isinstance(self.attack_timeline, list) else 0

        # Detections
        total_detections = len(self.detections) if isinstance(self.detections, list) else 0

        # Calculate detection coverage
        detected_stages = 0
        if attack_stages > 0 and total_detections > 0:
            # Match detections to attack events (simplified)
            detected_stages = min(total_detections, attack_stages)

        detection_coverage = (detected_stages / attack_stages * 100) if attack_stages > 0 else 0

        # Actions
        total_actions = len(self.actions) if isinstance(self.actions, list) else 0
        successful_actions = 0
        rolled_back_actions = 0

        if isinstance(self.actions, list):
            for action in self.actions:
                if action.get('status') == 'completed':
                    successful_actions += 1
                if action.get('rolled_back'):
                    rolled_back_actions += 1

        # Response effectiveness
        response_effectiveness = (successful_actions / total_detections * 100) if total_detections > 0 else 0

        # False positives (simplified: detections without corresponding attacks)
        false_positives = max(0, total_detections - attack_stages)

        # Time to detect (average)
        time_to_detect_values = []
        if isinstance(self.detections, list) and isinstance(self.attack_timeline, list):
            for detection in self.detections:
                det_time = detection.get('timestamp')
                # Find closest preceding attack
                # Simplified: just use first attack time
                if self.attack_timeline and det_time:
                    # Calculate time difference (simplified)
                    time_to_detect_values.append(30)  # Placeholder

        mean_time_to_detect = (sum(time_to_detect_values) / len(time_to_detect_values)) if time_to_detect_values else 0

        # Scores
        detection_score = min(100, detection_coverage + (10 if false_positives == 0 else 0))
        response_score = min(100, response_effectiveness + (10 if rolled_back_actions == 0 else 0))
        overall_score = (detection_score + response_score) / 2

        return {
            'attack_stages': attack_stages,
            'stages_detected': detected_stages,
            'detection_coverage': round(detection_coverage, 1),
            'total_detections': total_detections,
            'false_positives': false_positives,
            'mean_time_to_detect': round(mean_time_to_detect, 1),
            'total_actions': total_actions,
            'successful_actions': successful_actions,
            'rolled_back_actions': rolled_back_actions,
            'response_effectiveness': round(response_effectiveness, 1),
            'detection_score': round(detection_score, 1),
            'response_score': round(response_score, 1),
            'overall_score': round(overall_score, 1),
        }

    def generate_text_report(self, metrics: Dict[str, Any]) -> str:
        """Generate human-readable text report"""

        lines = []
        lines.append("=" * 80)
        lines.append("LONE WARRIOR LAB - SCENARIO REPORT")
        lines.append("=" * 80)
        lines.append("")
        lines.append(f"Scenario: {self.scenario_name}")
        lines.append(f"Run Date: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
        lines.append(f"Run Directory: {self.run_dir}")
        lines.append("")

        # Detection Metrics
        lines.append("DETECTION METRICS")
        lines.append("-" * 80)
        lines.append(f"Attack Stages:           {metrics['attack_stages']}")
        lines.append(f"Stages Detected:         {metrics['stages_detected']}")
        lines.append(f"Detection Coverage:      {metrics['detection_coverage']}%")
        lines.append(f"Total Detections:        {metrics['total_detections']}")
        lines.append(f"False Positives:         {metrics['false_positives']}")
        lines.append(f"Mean Time to Detect:     {metrics['mean_time_to_detect']}s")
        lines.append("")

        # Response Metrics
        lines.append("RESPONSE METRICS")
        lines.append("-" * 80)
        lines.append(f"Total Actions:           {metrics['total_actions']}")
        lines.append(f"Successful Actions:      {metrics['successful_actions']}")
        lines.append(f"Rolled Back Actions:     {metrics['rolled_back_actions']}")
        lines.append(f"Response Effectiveness:  {metrics['response_effectiveness']}%")
        lines.append("")

        # Timeline
        lines.append("TIMELINE")
        lines.append("-" * 80)
        if isinstance(self.timeline, list):
            for event in self.timeline:
                timestamp = event.get('timestamp', '')
                event_type = event.get('type', '')
                description = event.get('description', '')
                lines.append(f"{timestamp} - {event_type}: {description}")
        lines.append("")

        # Detections Detail
        lines.append("DETECTIONS")
        lines.append("-" * 80)
        if isinstance(self.detections, list) and self.detections:
            for detection in self.detections:
                timestamp = detection.get('timestamp', 'N/A')
                threat_type = detection.get('threat_type', 'unknown')
                confidence = detection.get('confidence', 0)
                description = detection.get('description', '')
                lines.append(f"{timestamp} - {threat_type} (confidence: {confidence})")
                lines.append(f"  {description}")
        else:
            lines.append("No detections recorded")
        lines.append("")

        # Actions Detail
        lines.append("ACTIONS TAKEN")
        lines.append("-" * 80)
        if isinstance(self.actions, list) and self.actions:
            for action in self.actions:
                timestamp = action.get('timestamp', 'N/A')
                action_type = action.get('action_type', 'unknown')
                status = action.get('status', 'unknown')
                target = action.get('target', 'N/A')
                lines.append(f"{timestamp} - {action_type}: {target} (status: {status})")
        else:
            lines.append("No actions taken")
        lines.append("")

        # Scores
        lines.append("SCORES")
        lines.append("-" * 80)
        lines.append(f"Detection Score:    {metrics['detection_score']}/100")
        lines.append(f"Response Score:     {metrics['response_score']}/100")
        lines.append(f"Overall Score:      {metrics['overall_score']}/100")
        lines.append("")

        # Pass/Fail
        threshold = 70
        status = "PASS" if metrics['overall_score'] >= threshold else "FAIL"
        lines.append(f"STATUS: {status} (threshold: {threshold})")
        lines.append("")

        lines.append("=" * 80)

        return "\n".join(lines)

    def generate_json_report(self, metrics: Dict[str, Any]) -> Dict[str, Any]:
        """Generate machine-readable JSON report"""

        return {
            'scenario': self.scenario_name,
            'run_date': datetime.now().isoformat(),
            'run_dir': str(self.run_dir),
            'metrics': metrics,
            'timeline': self.timeline,
            'detections': self.detections,
            'actions': self.actions,
            'attack_timeline': self.attack_timeline,
            'status': self.status,
            'scores': {
                'detection_score': metrics['detection_score'],
                'response_score': metrics['response_score'],
                'overall_score': metrics['overall_score'],
            }
        }

    def generate_html_report(self, metrics: Dict[str, Any]) -> str:
        """Generate HTML report"""

        html = f"""<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <title>LoneWarrior Lab Report - {self.scenario_name}</title>
    <style>
        body {{
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            max-width: 1200px;
            margin: 0 auto;
            padding: 20px;
            background-color: #f5f5f5;
        }}
        .header {{
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            padding: 30px;
            border-radius: 10px;
            margin-bottom: 30px;
        }}
        .header h1 {{
            margin: 0;
            font-size: 2.5em;
        }}
        .header p {{
            margin: 10px 0 0 0;
            opacity: 0.9;
        }}
        .metrics {{
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
            gap: 20px;
            margin-bottom: 30px;
        }}
        .metric-card {{
            background: white;
            padding: 20px;
            border-radius: 8px;
            box-shadow: 0 2px 4px rgba(0,0,0,0.1);
        }}
        .metric-card h3 {{
            margin-top: 0;
            color: #667eea;
        }}
        .metric-value {{
            font-size: 2em;
            font-weight: bold;
            color: #333;
        }}
        .section {{
            background: white;
            padding: 25px;
            border-radius: 8px;
            margin-bottom: 20px;
            box-shadow: 0 2px 4px rgba(0,0,0,0.1);
        }}
        .section h2 {{
            margin-top: 0;
            color: #667eea;
            border-bottom: 2px solid #667eea;
            padding-bottom: 10px;
        }}
        .timeline-event {{
            padding: 10px;
            border-left: 3px solid #667eea;
            margin: 10px 0;
            background: #f9f9f9;
        }}
        .detection {{
            padding: 15px;
            margin: 10px 0;
            background: #fff3cd;
            border-left: 4px solid #ffc107;
            border-radius: 4px;
        }}
        .action {{
            padding: 15px;
            margin: 10px 0;
            background: #d4edda;
            border-left: 4px solid #28a745;
            border-radius: 4px;
        }}
        .score {{
            text-align: center;
            padding: 30px;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            border-radius: 10px;
            font-size: 3em;
            font-weight: bold;
        }}
        .pass {{
            background: linear-gradient(135deg, #28a745 0%, #20c997 100%);
        }}
        .fail {{
            background: linear-gradient(135deg, #dc3545 0%, #fd7e14 100%);
        }}
    </style>
</head>
<body>
    <div class="header">
        <h1>🛡️ LoneWarrior Lab Report</h1>
        <p>Scenario: {self.scenario_name}</p>
        <p>Date: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}</p>
    </div>

    <div class="metrics">
        <div class="metric-card">
            <h3>Detection Coverage</h3>
            <div class="metric-value">{metrics['detection_coverage']}%</div>
            <p>{metrics['stages_detected']} / {metrics['attack_stages']} stages</p>
        </div>
        <div class="metric-card">
            <h3>Response Effectiveness</h3>
            <div class="metric-value">{metrics['response_effectiveness']}%</div>
            <p>{metrics['successful_actions']} / {metrics['total_actions']} actions</p>
        </div>
        <div class="metric-card">
            <h3>False Positives</h3>
            <div class="metric-value">{metrics['false_positives']}</div>
        </div>
        <div class="metric-card">
            <h3>Time to Detect</h3>
            <div class="metric-value">{metrics['mean_time_to_detect']}s</div>
        </div>
    </div>

    <div class="section">
        <h2>Detections</h2>
"""
        if isinstance(self.detections, list) and self.detections:
            for detection in self.detections:
                threat = detection.get('threat_type', 'unknown')
                confidence = detection.get('confidence', 0)
                desc = detection.get('description', '')
                html += f"""
        <div class="detection">
            <strong>{threat}</strong> (confidence: {confidence})<br>
            {desc}
        </div>
"""
        else:
            html += "<p>No detections recorded</p>"

        html += """
    </div>

    <div class="section">
        <h2>Actions Taken</h2>
"""
        if isinstance(self.actions, list) and self.actions:
            for action in self.actions:
                action_type = action.get('action_type', 'unknown')
                target = action.get('target', 'N/A')
                status = action.get('status', 'unknown')
                html += f"""
        <div class="action">
            <strong>{action_type}</strong>: {target}<br>
            Status: {status}
        </div>
"""
        else:
            html += "<p>No actions taken</p>"

        pass_fail = 'pass' if metrics['overall_score'] >= 70 else 'fail'
        status_text = 'PASS' if pass_fail == 'pass' else 'FAIL'

        html += f"""
    </div>

    <div class="section">
        <h2>Overall Score</h2>
        <div class="score {pass_fail}">
            {metrics['overall_score']}/100
            <br>
            <span style="font-size: 0.4em;">{status_text}</span>
        </div>
    </div>
</body>
</html>
"""
        return html


def main():
    parser = argparse.ArgumentParser(description='Generate LoneWarrior Lab reports')
    parser.add_argument('--scenario', required=True, help='Scenario name')
    parser.add_argument('--run-dir', required=True, help='Run directory')
    parser.add_argument('--output', help='Output text report path')
    parser.add_argument('--output-json', help='Output JSON report path')
    parser.add_argument('--output-html', help='Output HTML report path')

    args = parser.parse_args()

    run_dir = Path(args.run_dir)
    if not run_dir.exists():
        print(f"Error: Run directory not found: {run_dir}")
        sys.exit(1)

    # Generate report
    generator = ReportGenerator(args.scenario, run_dir)
    metrics = generator.calculate_metrics()

    # Text report
    if args.output:
        text_report = generator.generate_text_report(metrics)
        with open(args.output, 'w') as f:
            f.write(text_report)
        print(f"Text report written to: {args.output}")

    # JSON report
    if args.output_json:
        json_report = generator.generate_json_report(metrics)
        with open(args.output_json, 'w') as f:
            json.dump(json_report, f, indent=2)
        print(f"JSON report written to: {args.output_json}")

    # HTML report
    if args.output_html:
        html_report = generator.generate_html_report(metrics)
        with open(args.output_html, 'w') as f:
            f.write(html_report)
        print(f"HTML report written to: {args.output_html}")

    # Print summary to stdout
    print("\n" + "=" * 80)
    print(f"SUMMARY: {args.scenario}")
    print("=" * 80)
    print(f"Detection Score:  {metrics['detection_score']}/100")
    print(f"Response Score:   {metrics['response_score']}/100")
    print(f"Overall Score:    {metrics['overall_score']}/100")
    print("=" * 80)

    sys.exit(0)


if __name__ == '__main__':
    main()
