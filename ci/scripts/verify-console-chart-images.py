#!/usr/bin/env python3
"""Check that an approved Console chart PR can resolve both release images."""

import argparse
import json
from pathlib import Path
import re
import subprocess
import sys


class VerificationError(Exception):
    pass


def inspect_image(reference):
    try:
        subprocess.run(['docker', 'buildx', 'imagetools', 'inspect', reference], check=True)
    except (OSError, subprocess.CalledProcessError) as error:
        raise VerificationError(f'Could not verify image {reference}') from error


def verify(chart, values, note, branch, head, url):
    tag = chart['appVersion']
    if not re.fullmatch(r'v[0-9]+\.[0-9]+\.[0-9]+(?:-rc(?:\.[0-9]+)?)?', tag) or branch != f'dso-console-release-{tag}':
        raise VerificationError('Chart appVersion does not match the Console release branch')
    for key, expected in {'candidateTag': tag, 'appVersion': tag, 'chartVersion': chart['version'],
                          'helmHead': head, 'helmPullRequest': url}.items():
        if note.get(key) != expected:
            raise VerificationError(f'The tagged Console note does not approve this {key}')

    references = []
    for component in ('client', 'backend'):
        image = values[component]['image']
        repo = image['repository']
        if not re.fullmatch(r'ghcr\.io/cloud-pi-native/console/[a-z0-9-]+', repo):
            raise VerificationError(f'Unexpected image repository for {component}: {repo}')
        if (image.get('tag') or tag) != tag:
            raise VerificationError(f'The {component} image tag must match the candidate tag')
        references.append(f'{repo}:{tag}')
    for reference in references:
        inspect_image(reference)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for path in ('chart', 'values', 'note'):
        parser.add_argument(path, type=Path)
    for value in ('branch', 'head', 'url'):
        parser.add_argument(value)
    args = parser.parse_args()
    try:
        verify(*(json.loads(path.read_text()) for path in (args.chart, args.values, args.note)),
               args.branch, args.head, args.url)
    except (VerificationError, OSError, KeyError, TypeError, ValueError) as error:
        print(f'Console chart image verification failed: {error}', file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
