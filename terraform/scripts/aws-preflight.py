"""Read-only Academy inventory. Never prints AWS credentials or kubeconfigs."""
import argparse
import datetime
import json
from pathlib import Path
import boto3
from botocore.exceptions import BotoCoreError, ClientError

p = argparse.ArgumentParser()
p.add_argument('--profile', default='academy')
p.add_argument('--region', default='us-east-1')
p.add_argument('--out', required=True, help='Private evidence file outside Git')
a = p.parse_args()
session = boto3.Session(profile_name=a.profile, region_name=a.region)
report = {'timestamp_utc': datetime.datetime.now(datetime.timezone.utc).isoformat(), 'region_requested': a.region, 'checks': {}}

def check(name, service, method, **kwargs):
    try:
        result = getattr(session.client(service), method)(**kwargs)
        result.pop('ResponseMetadata', None)
        report['checks'][name] = {'status': 'read_succeeded', 'result': result}
        print(name + ': read succeeded')
        return result
    except (BotoCoreError, ClientError) as e:
        code = e.response['Error']['Code'] if isinstance(e, ClientError) else type(e).__name__
        report['checks'][name] = {'status': 'unverified', 'error_code': code}
        print(name + ': unverified (' + code + ')')

identity = check('identity', 'sts', 'get_caller_identity')
if identity:
    check('regions', 'ec2', 'describe_regions')
    profile = check('instance_profile', 'iam', 'get_instance_profile', InstanceProfileName='LabInstanceProfile')
    if profile:
        for role in profile['InstanceProfile']['Roles']:
            name = role['RoleName']
            check('role_' + name, 'iam', 'get_role', RoleName=name)
            check('role_attached_' + name, 'iam', 'list_attached_role_policies', RoleName=name)
            check('role_inline_' + name, 'iam', 'list_role_policies', RoleName=name)
    check('instance_types', 'ec2', 'describe_instance_types', InstanceTypes=['t3.small'])
    check('az_offerings', 'ec2', 'describe_instance_type_offerings', LocationType='availability-zone', Filters=[{'Name':'instance-type','Values':['t3.small']}])
    check('vcpu_quota', 'service-quotas', 'get_service_quota', ServiceCode='ec2', QuotaCode='L-1216C47A')
    check('instances', 'ec2', 'describe_instances')
    check('vpcs', 'ec2', 'describe_vpcs')
    check('volumes', 'ec2', 'describe_volumes')
    check('public_ips', 'ec2', 'describe_addresses')
    check('ssm_nodes', 'ssm', 'describe_instance_information')
    check('academy_budget_api', 'budgets', 'describe_budgets', AccountId=identity['Account'])
    check('ami', 'ssm', 'get_parameter', Name='/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64')
report['limitations'] = ['Successful read calls do not prove permissions to create resources or PassRole.', 'Verify remaining credits and restrictions in the Academy UI; Budgets API may be unavailable or unrelated.', 'Inventory calls may be paginated; use paginators before certifying account-wide quotas.']
dest=Path(a.out)
dest.parent.mkdir(parents=True, exist_ok=True)
dest.write_text(json.dumps(report, indent=2, default=str), encoding='utf-8')
raise SystemExit(0 if identity else 2)
