import importlib.util
from pathlib import Path
import subprocess
import unittest
from unittest.mock import patch


SCRIPT = Path(__file__).resolve().parents[1] / 'verify-console-chart-images.py'
SPEC = importlib.util.spec_from_file_location('chart_images', SCRIPT)
CHECK = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(CHECK)


class ChartImageTests(unittest.TestCase):
    def setUp(self):
        self.tag = 'v9.30.0-rc.2'
        self.pr = 'https://github.com/cloud-pi-native/helm-charts/pull/42'
        self.head = 'a' * 40
        self.chart = {'appVersion': self.tag, 'version': '3.0.6'}
        self.note = {'candidateTag': self.tag, 'appVersion': self.tag, 'chartVersion': '3.0.6',
                     'helmPullRequest': self.pr, 'helmHead': self.head}
        repo = 'ghcr.io/cloud-pi-native/console'
        self.values = {'client': {'image': {'repository': f'{repo}/client', 'tag': ''}},
                       'backend': {'image': {'repository': f'{repo}/server-nestjs'}}}

    def verify(self):
        CHECK.verify(self.chart, self.values, self.note, f'dso-console-release-{self.tag}', self.head, self.pr)

    def test_checks_the_registry_for_both_real_references(self):
        with patch.object(CHECK, 'inspect_image') as inspect:
            self.verify()
        self.assertEqual([call.args[0] for call in inspect.call_args_list], [
            f'ghcr.io/cloud-pi-native/console/client:{self.tag}',
            f'ghcr.io/cloud-pi-native/console/server-nestjs:{self.tag}',
        ])

    def test_missing_image_rejects_the_pr(self):
        command = ['docker', 'buildx', 'imagetools', 'inspect']
        with patch.object(CHECK.subprocess, 'run', side_effect=[None, subprocess.CalledProcessError(1, command)]):
            with self.assertRaisesRegex(CHECK.VerificationError, 'server-nestjs'):
                self.verify()

    def test_changed_head_or_pr_does_not_inherit_the_approval(self):
        for key in ('helmHead', 'helmPullRequest'):
            with self.subTest(key=key), patch.dict(self.note, {key: 'different'}):
                with self.assertRaisesRegex(CHECK.VerificationError, key):
                    self.verify()

    def test_tag_override_cannot_hide_a_missing_release_image(self):
        self.values['backend']['image']['tag'] = 'latest'
        with self.assertRaisesRegex(CHECK.VerificationError, 'backend.*tag'):
            self.verify()

    def test_wrong_chart_version_fails_before_the_registry(self):
        self.chart['version'] = '3.0.7'
        with patch.object(CHECK, 'inspect_image') as inspect:
            with self.assertRaisesRegex(CHECK.VerificationError, 'chartVersion'):
                self.verify()
        inspect.assert_not_called()


if __name__ == '__main__':
    unittest.main()
