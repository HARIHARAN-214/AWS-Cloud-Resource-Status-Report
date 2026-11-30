
import boto3
import csv
from datetime import datetime

REGION = "ap-southeast-2"
INSTANCE_ID = "i-0108e3488c3195c7f"

ec2 = boto3.client("ec2", region_name=REGION)

response = ec2.describe_instances(
    InstanceIds=[INSTANCE_ID]
)

instance = response["Reservations"][0]["Instances"][0]

status_response = ec2.describe_instance_status(
    InstanceIds=[INSTANCE_ID],
    IncludeAllInstances=True
)

statuses = status_response["InstanceStatuses"]

system_status = "unknown"
instance_status = "unknown"

if statuses:
    system_status = statuses[0]["SystemStatus"]["Status"]
    instance_status = statuses[0]["InstanceStatus"]["Status"]

name = "Unknown"
for tag in instance.get("Tags", []):
    if tag["Key"] == "Name":
        name = tag["Value"]

report = {
    "Report Time": datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
    "Instance ID": INSTANCE_ID,
    "Instance Name": name,
    "Instance Type": instance["InstanceType"],
    "State": instance["State"]["Name"],
    "Region": REGION,
    "System Status": system_status,
    "Instance Status": instance_status
}

with open("cloud_resource_report.csv", "w", newline="") as file:
    writer = csv.DictWriter(file, fieldnames=report.keys())
    writer.writeheader()
    writer.writerow(report)

print("Report generated successfully!")
print(report)
