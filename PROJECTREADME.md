This project was constructed on Quartus and made for a DE1-SoC board as the main game controller and engine.

The project file is vga_driver_to_frame_buf.qpf, which is the project folder that the entire project runs on in Quartus.

Inside the project file, the topmost file in the file hierarchy is vga_driver_to_frame_buf.v, which connects to and helps control all the other v files.

The project itself is a recreation of the classic arcade game Space Invaders.

Controls:
KEY0: Restart the Game
KEY1: Move the player icon left
KEY2: Move the player icon right
KEY3: Fire bullets
