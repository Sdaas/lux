# Context
This is a shell script that controls the Luxafor device on my computer using the 
pyluxafor library as described in pyluxafor-notes.md

# Functional Requirements
- Shell script/wrapper around pyluxfor that can be used to 
    - manage and monitor the server lifecycle
    - send commands to the server
- When the script is invoked, it should 
    - check if the server is running
    - if not then start the server
    - run the command

# Server Requirements
- server should be started in background with logging
- port number and secrets should be hard-coded into the script. Default 5001 and "batsignal"
- All logs to be send to ~/.lux folder. Create the folder if it does not exist

# Supported Commands

The following commands/options should be supported

- help
- verbose : prints the error message that we got from the server and other useful debug into
- color [red blue green cyan magenta yellow white off #RRGGBB]
- strobe [color]
- off
- police

# Other Requirements
- Defensive programming
- Do error checking
- Always Read the output of the pyluxa4 to check if the command succeeded