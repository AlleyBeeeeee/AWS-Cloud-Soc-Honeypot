#this builds our network sandbox, the target EC2 instance, the intentionally loose Security Group, and turns on GuardDuty.

# ******************************************************************************
# SECTION 1: NETWORK BOUNDARY (THE APARTMENT COMPLEX)
# ******************************************************************************

resource "aws_vpc" "soc_vpc" {
  # This creates a Virtual Private Cloud (VPC), which is your isolated private network in AWS.
  
  cidr_block           = "10.0.0.0/16"
  # This variable sets the IP address range for the whole network. 
  # /16 means you own all IP addresses from 10.0.0.0 to 10.0.255.255.
  
  enable_dns_hostnames = true
  # This setting ensures resources in this network get human-readable web addresses 
  # (like ec2.internal) instead of just raw numerical IP addresses.

  tags = {
    Name = "SOC-Sandbox-VPC"
    # This is a metadata tag that names this resource in your AWS console dashboard.
  }
}


# ******************************************************************************
# SECTION 2: THE ROOMS (SUBNETS)
# ******************************************************************************

resource "aws_subnet" "public_subnet" {
  # This creates a Subnet, which is a smaller room segmented inside your VPC.
  
  vpc_id                  = aws_vpc.soc_vpc.id
  # This links the subnet to our VPC. It tells Terraform to find the VPC resource 
  # named "soc_vpc" above and pull its automatically generated AWS identification number.
  
  cidr_block              = "10.0.1.0/24"
  # This carves out a smaller piece of the IP pool for this specific room. 
  # /24 means this subnet owns the IP range 10.0.1.0 through 10.0.1.255.
  
  map_public_ip_on_launch = true
  # This is the critical setting that makes this room "Public". Any virtual machine 
  # booted up inside this subnet will automatically get a public internet IP address.
  
  availability_zone       = "us-east-1a"
  # This specifies the exact physical AWS data center building where this network should live.

  tags = {
    Name = "SOC-Public-Subnet"
    # The name tag used to easily find this specific subnet on your AWS console.
  }
}


# ******************************************************************************
# SECTION 3: THE DOORS & SIGNAGE (INTERNET GATEWAY & ROUTING)
# ******************************************************************************

resource "aws_internet_gateway" "igw" {
  # This creates an Internet Gateway, which acts as the physical front door 
  # allowing traffic to travel between your VPC and the open internet.
  
  vpc_id = aws_vpc.soc_vpc.id
  # This specifies which VPC apartment gets this internet front door attached to it.

  tags = {
    Name = "SOC-Internet-Gateway"
    # The label for this specific internet gateway on your dashboard.
  }
}

resource "aws_route_table" "public_rt" {
  # This creates a Route Table, which is a set of road signs or GPS navigation rules 
  # that tells network traffic where it is allowed to go.
  
  vpc_id = aws_vpc.soc_vpc.id
  # Associates this roadmap blueprint directly to our VPC network.

  route {
    cidr_block = "0.0.0.0/0"
    # In networking, 0.0.0.0/0 means "anywhere on the public internet".
    
    gateway_id = aws_internet_gateway.igw.id
    # This combination tells data packets: "If you are trying to reach any address out 
    # on the public internet, exit directly through the Internet Gateway front door."
  }

  tags = {
    Name = "SOC-Public-RouteTable"
    # The dashboard label for this specific routing roadmap.
  }
}

resource "aws_route_table_association" "public_assoc" {
  # This block glues your navigation rules onto your specific room. 
  # A route table does nothing until you explicitly assign it to a subnet.
  
  subnet_id      = aws_subnet.public_subnet.id
  # The target subnet room we want to apply the rules to.
  
  route_table_id = aws_route_table.public_rt.id
  # The specific navigation roadmap we are assigning to that room.
}


# ******************************************************************************
# SECTION 4: THE FIREWALL BOUNCER (SECURITY GROUP)
# ******************************************************************************

resource "aws_security_group" "vulnerable_sg" {
  # This builds a Security Group, which is a virtual firewall that wraps directly 
  # around an individual server to inspect incoming and outgoing traffic.
  
  name        = "vulnerable-ssh-sg"
  # The name string assigned to this security group inside AWS.
  
  description = "Intentionally open SSH port for threat detection tracking"
  # A text description explaining what this firewall group is used for.
  
  vpc_id      = aws_vpc.soc_vpc.id
  # Attaches this firewall bouncer to our specific VPC environment.

  ingress {
    # INBOUND RULES: Rules for traffic attempting to get INSIDE our server.
    
    description = "Allow global SSH for honeypot tracking"
    # Notes explaining the purpose of this rule.
    
    from_port   = 22
    to_port     = 22
    # This targets Port 22, which is the standard network port used for 
    # SSH (Secure Shell) remote computer management.
    
    protocol    = "tcp"
    # Transmission Control Protocol, the reliable packet delivery format required for SSH.
    
    cidr_blocks = ["0.0.0.0/0"]
    # OUR BAIT: This allows absolutely any computer on the public internet to try to connect.
  }

  egress {
    # OUTBOUND RULES: Rules for traffic attempting to LEAVE our server.
    
    from_port   = 0
    to_port     = 0
    # Port 0 to 0 combined with protocol "-1" is an internal AWS shortcut meaning "All Ports".
    
    protocol    = "-1"
    # "-1" tells AWS to allow every single network protocol.
    
    cidr_blocks = ["0.0.0.0/0"]
    # This allows our server to reach out to any website on the internet, 
    # which it needs to do to download system patches or updates.
  }

  tags = {
    Name = "Vulnerable-SSH-SG"
    # The name tag for this virtual firewall on your AWS console.
  }
}


# ******************************************************************************
# SECTION 5: THE DISCOVERY ENGINE & LOGISTICS (DATA SOURCES & RESOURCES)
# ******************************************************************************

data "aws_ami" "amazon_linux" {
  # A 'data' block does not create anything. It queries the live AWS marketplace catalog 
  # to find real-time information so we don't have to guess or hardcode static values.
  
  most_recent = true
  # Always fetch the absolute newest version of this operating system available today.
  
  owners      = ["amazon"]
  # Only search for images built directly by Amazon to ensure it is clean and official.

  filter {
    name   = "name"
    values = ["al2023-ami-2023*-x86_64"]
    # This keyword search narrows down thousands of choices to pull the official 
    # Amazon Linux 2023 standard operating system image blueprint.
  }
}

resource "aws_instance" "honeypot" {
  # This builds your actual EC2 virtual server computer in the cloud.
  
  ami           = data.aws_ami.amazon_linux.id
  # This tells AWS which operating system template to load onto the machine. 
  # It references the unique ID discovered by the 'data' block query directly above.
  
  instance_type = "t3.micro"
  # Sets the compute hardware size. 't3.micro' gives us 2 virtual CPUs and 1GB of RAM, 
  # which keeps running costs incredibly cheap or free.
  
  subnet_id     = aws_subnet.public_subnet.id
  # Drops this virtual computer's physical location right inside our public subnet room.

  vpc_security_group_ids = [aws_security_group.vulnerable_sg.id]
  # Wraps our custom, wide-open firewall bouncer rules directly around this computer.

  tags = {
    Name = "SOC-Honeypot-Target"
    # Names the virtual server machine on your AWS dashboard.
  }
}


# ******************************************************************************
# SECTION 6: THE SIEM MONITORING DETECTOR (GUARDDUTY) (TEMPORARILY DISABLED)
# ******************************************************************************

# resource "aws_guardduty_detector" "soc_detector" {
#   enable = true 
#
#   tags = {
#     Name = "SOC-GuardDuty-Detector"
#   }
# }


# ******************************************************************************
# SECTION 7: BLUEPRINT OUTPUT PRINTS
# ******************************************************************************

output "instance_public_ip" {
  # This instructs Terraform to read the dynamic IP address AWS creates for your 
  # server and print it directly to your terminal screen when deployment finishes.
  
  value       = aws_instance.honeypot.public_ip
  description = "The public IP of our honeypot instance out on the web."
}

output "vulnerable_sg_id" {
  # This instructs Terraform to read the unique identification code assigned to 
  # your new firewall bouncer and print it to your terminal screen. 
  # Our future automated defense script will need this ID to lock down the attacker.
  
  value       = aws_security_group.vulnerable_sg.id
  description = "The Security Group ID our future Lambda function will target to lock down."
}