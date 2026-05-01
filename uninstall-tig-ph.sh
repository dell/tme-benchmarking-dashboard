#
# Copyright (c) 2025-2026, Dell Inc. All rights reserved.
# Redistribution and use in source and binary forms, with or without modification, 
# are permitted provided that the following conditions are met:
#    * Redistributions of source code must retain the above copyright
#      notice, this list of conditions and the following disclaimer.
#    * Redistributions in binary form must reproduce the above copyright
#      notice, this list of conditions and the following disclaimer in the
#      documentation and/or other materials provided with the distribution.
#    * Neither the name of the Dell, Inc. nor the
#      names of its contributors may be used to endorse or promote products
#      derived from this software without specific prior written permission.
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" 
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE 
# IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE 
# ARE DISCLAIMED. IN NO EVENT SHALL Dell, Inc. BE LIABLE FOR ANY DIRECT, 
# INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES 
# (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR 
# SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) 
# HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, 
# STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN 
# ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE 
# POSSIBILITY OF SUCH DAMAGE.
#

#!/bin/bash

echo -e "\e[31m"
read -p "This will destory all Docker containers, Images and Volums!!!
Do you want to continue? Type Yes to proceed: " answer

if [[ "$answer" == "Yes" ]]; then
    # Second prompt
    echo ""
    read -p "Are you absolutely sure? Type Yes again to confirm: " confirm
    if [[ "$confirm" == "Yes" ]]; then
	echo -ne "\e[0m"
	echo ""
    	echo "Continuing..."
	echo -e "\e[31m"
    	echo "Stopping All Containers and removing All Volumes..."
	docker compose down -v
	echo -ne "\e[0m"
    	echo "Done!"

	echo ""
	echo -e "\e[31m"
    	echo "Removing All Images..."
	echo -ne "\e[0m"
	docker rmi $(docker images -aq)
	echo -ne "\e[0m"
    	echo "Done!"

    	echo ""
	echo -e "\e[31m"
	echo "Deleting token remnants if needed..."
	echo -ne "\e[0m"
	rm -f token.txt puretoken.txt
    	echo "Done!"

    	echo ""
	echo -e "\e[31m"
	echo "Deleting pgdata folder..."
	echo -ne "\e[0m"
	rm -r ./postgres/pgdata
    	echo "Done!"

	echo -e "\e[31m"
	echo "Removing token from .env file..."
	sed -i 's/^INFLUXDB_TOKEN=.*/INFLUXDB_TOKEN=/' .env
	echo -ne "\e[0m"
    	echo "Done!"

	echo -e "\e[31m"
	echo "Removing run output file..."
	rm -r ./run-output.txt
	echo -ne "\e[0m"
    	echo "Done!"

	echo -e "\e[31m"
	echo "Removing iDRAC URL and credentials from .env file..."
	sed -i 's/^IDRAC_URL=.*/IDRAC_URL=/' .env
	sed -i 's/^IDRAC_USER=.*/IDRAC_USER=/' .env
	sed -i 's/^IDRAC_PASSWORD=.*/IDRAC_PASSWORD=/' .env
	echo -ne "\e[0m"
    	echo "Done!"

	echo -e "\e[31m"
	echo "Removing URL env variable..."
	unset URL
	echo -ne "\e[0m"
    	echo "Done!"

	echo -e "\e[31m"
	echo "Removing IPMI Tools package..."
	echo -ne "\e[0m"
	apt remove ipmitool -y
    	echo "Done!"

    	echo ""
	echo -e "\e[31m"
    	echo "All Containers, Images and Volumes for TIG-PH stack have been removed!"
	echo -e "\e[0m"

    else
	echo -e "\e[0m"
       	echo "Second confirmation failed. Exiting..."
        exit 1
    fi

else
    echo -e "\e[0m"
    echo "Exiting..."
    echo ""
    exit 1
fi
