# Kindle Clock

This turns a Kindle Paperwhite into a pretty dashboard with weather and tasks info

Forked from github.com/mattzzw/kindle-clock and modified it to also hold my tasks from Tasknotes
<p align='center'>
  <img src="assets/kindle.png" alt='showcase image of the clock'/>
</p>

Modifications from the original:

* Reimplemented nicer weather info via wttr.in
* Added Tasknotes integration via the helper script to fetch tasks
* Made a checkerboard like pattern for the tasks
* Shows a nice image at the corner of the screen :)
* Reduced number of wakes:
  * During the day, once every hour
  * During the night, from `NIGHT_START` to `NIGHT_END`
* Added a preferences file (WIP)

I've tried to remove magic numbers but these settings are specifically finetuned for my kindle so you might have to tweak some numbers for it to display properly

The preference file lets you change:

* City, for the weather
* Number of rows and columns for the tasks
* Night time interval

With the current settings the device lasts about 24 days between recharge cycles

## What's what

* `kindle-clock.sh`: Startup file
  * `setup.sh`: Starts the kindle in "dashboard mode", disabling useless processes
  * `loop.sh`: Main loop, displays weather and tasks, suspend to RAM and wakeup
* Utilities
  * `drawing_funcs.sh`, `system_funcs.sh`
  * `preferences.json`: Preference file
* Menu
  * `config.xml`: KUAL config file
  * `menu.json`: KUAL config file
* Server
  
The script logs to `./logs/clock.log`.

## Installation

* create directory `/mnt/us/extensions/dashboard` (you can choose another name for this last directory as long as it's in `/mnt/us/extensions/`
* copy everything to the newly created directory
* the code expects tasks in `local_task_path`, will need to define a contract shape

## Starting Clock

Open up KUAL and press 'Weather - Task dashboard'

**Debug**: You can do a single pass of the script by choosing the DEBUG version instead. Once the tasks are shown you may go back to using the kindle normally

## Manual refresh

To manually refresh the screen, simply press the power button and wait for the screen to refresh

## Stopping

Force reboot kindle by holding the power button until it resets (varies, ~17s on my device)

## Todo list (heh)

* [x] Parametrize the grid
* [ ] Define a single contract for how tasks are ingested to support other task sources
* [x] Remove the remaining magic numbers
* [x] Add a showcase image
* [ ] Find more useless processes to stop
* [x] Estimate the power consumption of different parts of the script
  * [x] Normal use
  * [x] Without enabling wifi to update time and tasks
  * [ ] Without refreshing the screen and redrawing the tasks
  * [ ] Without any of the above (night mode)
* [x] Make a decent configuration file
  * [ ] Avoid having to specify the timezone
  * [ ] Better customizability of which tasks to show
* [ ] Make server scripts generic
