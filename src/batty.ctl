@ $4000 expand=#DEF(#INVERTMASK(a) #PUSHS #FOR(0,#PEEK($a)*#PEEK($a+1)-1)(n,#POKES($a+2+2*n,255-#PEEK($a+2+2*n))))
@ $4000 expand=#DEF(#PLAYFIELD(n) #PUSHS #SIM($$B9E8,$$6800)#POKES$$B7EA,$n,2;$$B7E8,1;$$BF7B,$$C3;$$BF7C,$$C5;$$BF7D,$$BF;$$8D97,$$18#SIM($$BA61,$$BA4C))
@ $4000 expand=#DEF(#SERVE #PLAYFIELD(0)#SIM($$BE6D,$$BE54))
@ $4000 expand=#DEF(#LEADIN(a) #POKES$$6200,$$AF;$$6201,$$D3;$$6202,$$FE;$$6203,$$16;$$6204,$$40;$$6205,$$CD;$$6206,$$D3;$$6207,$$97;$$6208,$$C3#POKES($$6209,$a%256)#POKES($$620A,$a/256))
@ $4000 start
@ $4000 equ=SCREEN_BASE=$4000
@ $4000 equ=ATTR_BASE=$5800
@ $4000 equ=saved_backgrounds=$D000
@ $4000 equ=attr_buffer=$D700
@ $4000 equ=screen_buffer=$DA00
@ $4000 equ=shift_tables=$F200
@ $4000 org
@ $4000 label=loading_screen
b $4000 Loading screen
N $4000 #UDGTABLE { #SCR2(loading_screen) } TABLE#
B $4000,6144,8 Pixels
B $5800,768,8 Attributes
@ $5B00 label=unused_5b00
u $5B00 Unused bytes
S $5B00,256
@ $5C00 label=rom_variables
g $5C00 ROM system variables
D $5C00 The ROM interrupt routine updates the keyboard state and the frame counter.
S $5C00,120 Keyboard state, streams and BASIC settings
@ $5C78 label=rom_frames
W $5C78,2 Frame counter, low word
B $5C7A,1 Frame counter, high byte
S $5C7B,59 Graphics, print position and memory limits
@ $5CB6 label=unused_5cb6
u $5CB6 Unused bytes
S $5CB6,34
@ $5CD8 label=draw_cost
g $5CD8 Play counters
B $5CD8,1 Draw cost of the pass
@ $5CD9 label=balls_in_play
B $5CD9,1 Balls in play, 0–3
B $5CDA,1 Unused
@ $5CDB label=brick_hit
B $5CDB,1 1 if the last object tested against the bricks touched one, else 0
@ $5CDC label=balls_and_bullets
B $5CDC,1 Balls and bullets handled in the pass
@ $5CDD label=score_changed
B $5CDD,1 0 if the screen shows the present score, any other value if it does not
@ $5CDE label=stack_space
s $5CDE Stack
D $5CDE #R$6800 starts the stack at the top of this space.
S $5CDE,802 Return addresses and saved registers
@ $6000 label=object_defaults
s $6000 Start values of the objects
D $6000 A copy of the #R$9AD0(objects in play) as a serve finds them, 22 bytes per object in the same order. #R$B9B1 fills this space.
S $6000,242 Object records
@ $60F2 label=unused_60f2
u $60F2 Unused bytes
S $60F2,14
@ $6100 label=other_player_bricks
s $6100 Brick layout of the other player
D $6100 The bricks that the other player left, in the #R$6CBD(layout format). #R$B9E8 fills this space, and #R$BE0C swaps the players' bricks through it.
S $6100,180 Rows of bricks
@ $61B4 label=unused_61b4
u $61B4 Unused bytes
S $61B4,1612
@ $6800 label=start
c $6800 Prepare the graphics and start the game
D $6800 Prepares the shift tables and the sprites for the start of the game.
  $6800 Keep interrupts off, because one would write over a sprite that the drawers read with POP.
@ $6801 ssub=LD SP,stack_space+$0322
  $6801 Give the game a stack of its own.
  $6804 Turn the border black.
  $6807 Start with the tables for a shift of one pixel.
@ $680C label=shift_tables_pair
  $680C Start a pair of tables with a blank byte.
@ $680E label=shift_tables_value
  $680E Take the next byte value.
@ $6811 label=shift_tables_pixel
  $6811 Shift it right pixel by pixel, and collect the pixels that leave it in #REGa.
  $6817 Store these pixels in the second table of the pair and the shifted byte in the first. Is another byte value left?
  $681F Go on until the tables for a shift of seven pixels are ready.
  $6825
@ $6828 ssub=LD IX,sprites_bat
N $6828 The stored image bytes mark the ink. The drawers, #R$99EB(without a shift) and #R$9A38(with one), need them to mark the blank pixels. The loop below exchanges ink and blank within the mask.
  $6828 Start at the bat sprites, the first of the sprite lists.
@ $682C label=prepare_sprite
  $682C Is another sprite left?
N $6836 A second turn over the same sprite undoes the first. A sprite with two places in the lists therefore has a third.
  $6836 Step to the next entry.
  $683A Read the width and the height of this sprite.
@ $683E label=prepare_row
  $683E Set the count of bytes in this pixel row.
@ $683F label=prepare_byte
  $683F Exchange ink and blank in the image byte, within the mask.
  $6846 Is another pixel row left?
  $6849 Go on with the next sprite.
@ $684B label=prepare_done
  $684B The loop needed the whole rocket. Until the rocket takes off, its sprite serves as the Rocket prize, which shows only the top of it.
  $6850
@ $6853 label=make_shifted_sprites
c $6853 Make the shifted copies of sprites
D $6853 Writes every copy that the #R$68D7(list of shifted copies) asks for.
  $6853 Start at the top of the list.
@ $6857 label=make_copies_entry
  $6857 Does the list end here?
  $6860 Read the shifts to make and the place of the first copy. Drop the lowest bit, which stands for no shift.
  $686B Start with a shift of one pixel.
@ $686D ssub=LD (shift_count+1),A
@ $6870 label=make_copies_shift
  $6870 Make a copy if the list asks for this shift.
  $6877 Does the list ask for a larger shift?
@ $687B ssub=LD A,(shift_count+1)
  $687B Go on with the next shift.
@ $687F ssub=LD (shift_count+1),A
@ $6884 label=make_copies_next
  $6884 Go on with the next sprite in the list.
@ $688B label=shift_sprite
c $688B Write one shifted copy of a sprite
D $688B Writes a copy that is one byte wider than its source and shifted to the right. The caller stores the shift in the code beforehand.
R $688B I:HL source sprite
R $688B I:DE destination of the copy, which must hold zeros
R $688B O:DE first address after the copy
R $688B O:HL unchanged
  $688B Write the size of the copy. The extra byte of width takes the pixels that leave the sprite on the right.
@ $688D ssub=LD (shift_columns+1),A
@ $6898 label=shift_sprite_row
  $6898 Set the count of pixel rows aside.
@ $6899 label=shift_columns
  $6899 The operand holds the width of the sprite in bytes.
@ $689B label=shift_sprite_byte
  $689B Read a mask byte and an image byte.
  $68A1 Empty the spill.
@ $68A4 label=shift_count
  $68A4 The operand holds the number of pixels to shift.
@ $68A6 label=shift_sprite_pixel
  $68A6 Move both bytes one pixel to the right. The pixels that leave them go into the spill, one byte for the mask and one for the image.
  $68B0 Merge the shifted pair with the spill from the pair to the left. Its own spill starts the next pair to the right.
@ $68B2 ssub=LD (shift_pixels_spill+1),A
@ $68B6 ssub=LD (shift_pixels+1),A
@ $68BF label=shift_pixels
@ $68C8 label=shift_pixels_spill
  $68CB Step back to the spill, where the next pair goes. Is another pair left in this pixel row?
  $68CF Step over the last spill, which ends the pixel row. Is another one left?
  $68D5 Hand back the source for the next copy.
  $68D6
@ $68D7 label=shifted_copies
b $68D7 Sprites that get shifted copies
D $68D7 #TABLE(default) { =h Offset | =h Field } { 0–1 | Source sprite } { 2 | Shifts to make: a set bit N asks for a copy shifted right by N pixels, and bit 0 is ignored } { 3–4 | Destination of the first copy. The copies follow one another } TABLE# A zero source ends the list.
W $68D7,2 Source: the ball
B $68D9,1 Shifts of the ball
W $68DA,2 Destination of the first shifted ball
W $68DC,2 Source: the normal bat
B $68DE,1 Shifts of the normal bat
W $68DF,2 Destination of the first shifted normal bat
W $68E1,2 Source: the wide bat
B $68E3,1 Shifts of the wide bat
W $68E4,2 Destination of the first shifted wide bat
W $68E6,2 Source: the gun bat
B $68E8,1 Shifts of the gun bat
W $68E9,2 Destination of the first shifted gun bat
W $68EB,2 End of the list
@ $68ED label=spr_1up
b $68ED "1UP" sprite
N $68ED #UDGTABLE { #INVERTMASK($68ED)#UDGARRAY3,71,3,6,mask=2($68F0-$68F4-2-48:$68EF-$68F3-2-48)(spr_1up)#POPS } TABLE#
B $68ED,2 Width in bytes and height in pixel rows
B $68EF,48,6 Bitmap, a mask byte before each image byte
@ $691F label=spr_2up
b $691F "2UP" sprite
N $691F #UDGTABLE { #INVERTMASK($691F)#UDGARRAY3,71,3,6,mask=2($6922-$6926-2-48:$6921-$6925-2-48)(spr_2up)#POPS } TABLE#
B $691F,2 Width in bytes and height in pixel rows
B $6921,48,6 Bitmap, a mask byte before each image byte
@ $6951 label=spr_high_score
b $6951 "HI" sprite
N $6951 #UDGTABLE { #INVERTMASK($6951)#UDGARRAY2,71,3,4,mask=2($6954-$6956-2-32:$6953-$6955-2-32)(spr_high_score)#POPS } TABLE#
B $6951,2 Width in bytes and height in pixel rows
B $6953,32,4 Bitmap, a mask byte before each image byte
@ $6973 label=spr_score_digits
b $6973 Score digit sprites
D $6973 The digits 0 to 9, one byte column wide and 8 pixel rows high. A row is a mask byte and an image byte.
N $6973 #UDGTABLE { #INVERTMASK($6973)#UDGARRAY10,71,3,2,mask=2($6976-$6A06-16:$6975-$6A05-16)(spr_score_digits)#POPS } TABLE#
B $6973,2 Size of the ten digits side by side: width in bytes and height in pixel rows
@ $6975 label=spr_score_digits_rows
B $6975,16,2 Digit 0
B $6985,16,2 Digit 1
B $6995,16,2 Digit 2
B $69A5,16,2 Digit 3
B $69B5,16,2 Digit 4
B $69C5,16,2 Digit 5
B $69D5,16,2 Digit 6
B $69E5,16,2 Digit 7
B $69F5,16,2 Digit 8
B $6A05,16,2 Digit 9
@ $6A15 label=font
b $6A15 Game font
D $6A15 43 glyphs in glyph-code order, 8 pixels wide and 6 rows high. The bytes of a glyph are its rows, from the top row down. The digits come first, then the letters, then the punctuation and symbols.
N $6A15 #UDGTABLE { #UDGARRAY10,71,3,tindex=1($6A15-$6A4B-6){height=18}(font_digits) } { #UDGARRAY13,71,3,tindex=1($6A51-$6A99-6){height=18}(font_letters_a_m) } { #UDGARRAY13,71,3,tindex=1($6A9F-$6AE7-6){height=18}(font_letters_n_z) } { #UDGARRAY7,71,3,tindex=1($6AED-$6B11-6){height=18}(font_symbols) } TABLE#
B $6A15,258,6 Glyphs
@ $6B17 label=unused_6b17
u $6B17 Unused bytes
@ $6B3F label=border_left_bar
b $6B3F Left side of the border: bar
N $6B3F #UDGTABLE { #UDGARRAY1,,3,1,flip=2,tindex=1($6B41-$6B59-1-8)[$6B63-$6B66](border_left_bar) } TABLE#
B $6B3F,2 Width in bytes and height in pixel rows
B $6B41,32,8 Pixels, from the bottom row up
B $6B61,2 Width and height in character cells
B $6B63,4,4 Attributes, from the bottom row up
@ $6B67 label=border_right_bar
b $6B67 Right side of the border: bar
N $6B67 #UDGTABLE { #UDGARRAY1,,3,1,flip=2,tindex=1($6B69-$6B81-1-8)[$6B8B-$6B8E](border_right_bar) } TABLE#
B $6B67,2 Width in bytes and height in pixel rows
B $6B69,32,8 Pixels, from the bottom row up
B $6B89,2 Width and height in character cells
B $6B8B,4,4 Attributes, from the bottom row up
@ $6B8F label=border_left_pipe
b $6B8F Left side of the border: pipe
N $6B8F #UDGTABLE { #UDGARRAY1,,3,1,flip=2,tindex=1($6B91-$6BA1-1-8)[$6BAB-$6BAD](border_left_pipe) } TABLE#
B $6B8F,2 Width in bytes and height in pixel rows
B $6B91,24,8 Pixels, from the bottom row up
B $6BA9,2 Width and height in character cells
B $6BAB,3,3 Attributes, from the bottom row up
@ $6BAE label=border_right_pipe
b $6BAE Right side of the border: pipe
N $6BAE #UDGTABLE { #UDGARRAY1,,3,1,flip=2,tindex=1($6BB0-$6BC0-1-8)[$6BCA-$6BCC](border_right_pipe) } TABLE#
B $6BAE,2 Width in bytes and height in pixel rows
B $6BB0,24,8 Pixels, from the bottom row up
B $6BC8,2 Width and height in character cells
B $6BCA,3,3 Attributes, from the bottom row up
@ $6BCD label=border_top_left_corner
b $6BCD Top of the border: left corner
N $6BCD #UDGTABLE { #UDGARRAY4,,3,4,flip=2,tindex=1($6BCF-$6BD2-1-32)[$6BF1-$6BF4](border_top_left_corner) } TABLE#
B $6BCD,2 Width in bytes and height in pixel rows
B $6BCF,32,4 Pixels, from the bottom row up
B $6BEF,2 Width and height in character cells
B $6BF1,4,4 Attributes, from the bottom row up
@ $6BF5 label=border_top_left_pipe
b $6BF5 Top of the border: pipe of the left half
N $6BF5 #UDGTABLE { #UDGARRAY4,,3,4,flip=2,tindex=1($6BF7-$6BFA-1-32)[$6C19-$6C1C](border_top_left_pipe) } TABLE#
B $6BF5,2 Width in bytes and height in pixel rows
B $6BF7,32,4 Pixels, from the bottom row up
B $6C17,2 Width and height in character cells
B $6C19,4,4 Attributes, from the bottom row up
@ $6C1D label=border_top_left_bar
b $6C1D Top of the border: bar of the left half
N $6C1D #UDGTABLE { #UDGARRAY4,,3,4,flip=2,tindex=1($6C1F-$6C22-1-32)[$6C41-$6C44](border_top_left_bar) } TABLE#
B $6C1D,2 Width in bytes and height in pixel rows
B $6C1F,32,4 Pixels, from the bottom row up
B $6C3F,2 Width and height in character cells
B $6C41,4,4 Attributes, from the bottom row up
@ $6C45 label=border_top_right_pipe
b $6C45 Top of the border: pipe of the right half
N $6C45 #UDGTABLE { #UDGARRAY4,,3,4,flip=2,tindex=1($6C47-$6C4A-1-32)[$6C69-$6C6C](border_top_right_pipe) } TABLE#
B $6C45,2 Width in bytes and height in pixel rows
B $6C47,32,4 Pixels, from the bottom row up
B $6C67,2 Width and height in character cells
B $6C69,4,4 Attributes, from the bottom row up
@ $6C6D label=border_top_right_bar
b $6C6D Top of the border: bar of the right half
N $6C6D #UDGTABLE { #UDGARRAY4,,3,4,flip=2,tindex=1($6C6F-$6C72-1-32)[$6C91-$6C94](border_top_right_bar) } TABLE#
B $6C6D,2 Width in bytes and height in pixel rows
B $6C6F,32,4 Pixels, from the bottom row up
B $6C8F,2 Width and height in character cells
B $6C91,4,4 Attributes, from the bottom row up
@ $6C95 label=border_top_right_corner
b $6C95 Top of the border: right corner
N $6C95 #UDGTABLE { #UDGARRAY4,,3,4,flip=2,tindex=1($6C97-$6C9A-1-32)[$6CB9-$6CBC](border_top_right_corner) } TABLE#
B $6C95,2 Width in bytes and height in pixel rows
B $6C97,32,4 Pixels, from the bottom row up
B $6CB7,2 Width and height in character cells
B $6CB9,4,4 Attributes, from the bottom row up
@ $6CBD label=layouts
w $6CBD Brick layouts
D $6CBD The address of each layout, in layout order. The layout format is 12 rows of 15 places, one byte per place, from the top row down and from left to right. #TABLE(default) { =h Bit | =h Value } { 7 | 1 if the place holds no brick } { 6 | Set together with bit 7 in a place that never holds a brick } { 5 | 1 if the brick is unbreakable } { 4 | 1 if the next hit breaks the brick } { 0–3 | Kind of brick, which sets its color and whether its points double } TABLE#
@ $6CDB label=layout_1
g $6CDB Layout 1
N $6CDB #UDGTABLE { #PLAYFIELD(0)#SCR2(layout_1)#POPS } TABLE#
B $6CDB,180,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7 Bricks in the #R$6CBD(layout format)
@ $6D8F label=layout_2
g $6D8F Layout 2
N $6D8F #UDGTABLE { #PLAYFIELD(1)#SCR2(layout_2)#POPS } TABLE#
B $6D8F,180,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7 Bricks in the #R$6CBD(layout format)
@ $6E43 label=layout_3
g $6E43 Layout 3
N $6E43 #UDGTABLE { #PLAYFIELD(2)#SCR2(layout_3)#POPS } TABLE#
B $6E43,180,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7 Bricks in the #R$6CBD(layout format)
@ $6EF7 label=layout_4
g $6EF7 Layout 4
N $6EF7 #UDGTABLE { #PLAYFIELD(3)#SCR2(layout_4)#POPS } TABLE#
B $6EF7,180,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7 Bricks in the #R$6CBD(layout format)
@ $6FAB label=layout_5
g $6FAB Layout 5
N $6FAB #UDGTABLE { #PLAYFIELD(4)#SCR2(layout_5)#POPS } TABLE#
B $6FAB,180,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7 Bricks in the #R$6CBD(layout format)
@ $705F label=layout_6
g $705F Layout 6
N $705F #UDGTABLE { #PLAYFIELD(5)#SCR2(layout_6)#POPS } TABLE#
B $705F,180,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7 Bricks in the #R$6CBD(layout format)
@ $7113 label=layout_7
g $7113 Layout 7
N $7113 #UDGTABLE { #PLAYFIELD(6)#SCR2(layout_7)#POPS } TABLE#
B $7113,180,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7 Bricks in the #R$6CBD(layout format)
@ $71C7 label=layout_8
g $71C7 Layout 8
N $71C7 #UDGTABLE { #PLAYFIELD(7)#SCR2(layout_8)#POPS } TABLE#
B $71C7,180,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7 Bricks in the #R$6CBD(layout format)
@ $727B label=layout_9
g $727B Layout 9
N $727B #UDGTABLE { #PLAYFIELD(8)#SCR2(layout_9)#POPS } TABLE#
B $727B,180,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7 Bricks in the #R$6CBD(layout format)
@ $732F label=layout_10
g $732F Layout 10
N $732F #UDGTABLE { #PLAYFIELD(9)#SCR2(layout_10)#POPS } TABLE#
B $732F,180,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7 Bricks in the #R$6CBD(layout format)
@ $73E3 label=layout_11
g $73E3 Layout 11
N $73E3 #UDGTABLE { #PLAYFIELD(10)#SCR2(layout_11)#POPS } TABLE#
B $73E3,180,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7 Bricks in the #R$6CBD(layout format)
@ $7497 label=layout_12
g $7497 Layout 12
N $7497 #UDGTABLE { #PLAYFIELD(11)#SCR2(layout_12)#POPS } TABLE#
B $7497,180,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7 Bricks in the #R$6CBD(layout format)
@ $754B label=layout_13
g $754B Layout 13
N $754B #UDGTABLE { #PLAYFIELD(12)#SCR2(layout_13)#POPS } TABLE#
B $754B,180,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7 Bricks in the #R$6CBD(layout format)
@ $75FF label=layout_14
g $75FF Layout 14
N $75FF #UDGTABLE { #PLAYFIELD(13)#SCR2(layout_14)#POPS } TABLE#
B $75FF,180,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7 Bricks in the #R$6CBD(layout format)
@ $76B3 label=layout_15
g $76B3 Layout 15
N $76B3 #UDGTABLE { #PLAYFIELD(14)#SCR2(layout_15)#POPS } TABLE#
B $76B3,180,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7,8,7 Bricks in the #R$6CBD(layout format)
@ $7767 label=get_sprite
@ $7767 ssub=LD HL,sprite_sets-2
c $7767 Get the sprite of an object
R $7767 I:IX object whose kind and frame select the sprite
R $7767 O:DE address of the sprite, which opens on its width and height
  $7767 Find the sprite list for this kind of object. The kind numbers start at 1, so the look-up starts one entry early.
  $7776 Take the sprite of the present frame from the list.
  $777F
@ $7780 label=sprite_sets
w $7780 Sprite sets by kind of object
D $7780 The sprite list of each kind of object, in the order of the kind numbers, which start at 1.
@ $7796 label=sprites_bat
w $7796 Bat sprites
  $77A2 Gun change, frame 1, as the gun opens
  $77A4 Gun change, frame 2, as the gun opens
  $77A6 Gun change, frame 3, as the gun opens
  $77A8,2 Gun change, frame 4, as the gun opens
  $77AE Gun change, frame 4, as the gun closes
  $77B0 Gun change, frame 3, as the gun closes
  $77B2 Gun change, frame 2, as the gun closes
  $77B4 Gun change, frame 1, as the gun closes
  $77B6 Gun change, frame 1, for the startup loop
  $77B8 Gun change, frame 2, for the startup loop
  $77BA Gun change, frame 3, for the startup loop
  $77BC Gun change, frame 4, for the startup loop
@ $77BE label=sprites_ball
w $77BE Ball sprites
@ $77D0 label=sprites_prize_or_bomb
w $77D0 Prize or bomb sprites
@ $77E6 label=sprites_bullet
w $77E6 Bullet sprites
@ $77F2 label=sprites_rocket
w $77F2 Rocket animation
@ $77F8 label=sprites_spark
w $77F8 Spark animation
@ $7802 label=prep_ufo
w $7802 UFO sprites to prepare at startup
@ $780E label=sprites_bird
w $780E Bird animation
@ $7824 label=prep_alien_blast
w $7824 Alien blast sprites to prepare at startup
@ $782E label=sprites_item
w $782E Playfield item sprites
@ $783E label=sprites_400_point_sign
w $783E 400-point sign sprites
  $7840 End of the sprites to prepare at startup
@ $7842 label=sprites_alien_blast
w $7842 Alien blast animation
@ $7856 label=sprites_ufo
w $7856 UFO animation
@ $786A label=spr_bomb
b $786A Bomb
N $786A #UDGTABLE { #INVERTMASK($786A)#UDGARRAY2,71,3,4,mask=2($786D-$788F-2-32:$786C-$788E-2-32)(spr_bomb)#POPS } TABLE#
B $786A,1 Width in bytes
B $786B,1 Height in pixel rows
B $786C,64,4 Bitmap, a mask byte before each image byte
@ $78AC label=spr_magnet_off
b $78AC Magnet, off
N $78AC #UDGTABLE { #INVERTMASK($7938)#UDGARRAY4,71,3,8,mask=2($793B-$7A01-2-64:$793A-$7A00-2-64){height=90}(*magnet)#POPS#INVERTMASK($78AC)#POKES$7938,255,3,2;$7939,0,3,2#UDGARRAY3,71,3,6,mask=2($78AF-$7913-2-48:$78AE-$7912-2-48)(*off)#POPS#OVER0,0(magnet,off)#FRAMES(magnet)(spr_magnet_off) } TABLE#
B $78AC,1 Width in bytes
B $78AD,1 Height in pixel rows
B $78AE,138,6 Bitmap, a mask byte before each image byte
@ $7938 label=spr_magnet_on
g $7938 Magnet, on
N $7938 #UDGTABLE { #INVERTMASK($7938)#UDGARRAY4,71,3,8,mask=2($793B-$7A01-2-64:$793A-$7A00-2-64){height=90}(spr_magnet_on)#POPS } TABLE#
B $7938,1 Width in bytes
@ $7939 label=spr_magnet_on_height
B $7939,1 Height in pixel rows
B $793A,240,8 Bitmap, a mask byte before each image byte
@ $7A2A label=spr_divider
b $7A2A Double Play divider
N $7A2A #UDGTABLE { #INVERTMASK($7A2A)#UDGARRAY2,71,3,4,mask=2($7A2D-$7A6F-2-32:$7A2C-$7A6E-2-32)(spr_divider)#POPS } TABLE#
B $7A2A,1 Width in bytes
B $7A2B,1 Height in pixel rows
B $7A2C,96,4 Bitmap, a mask byte before each image byte
@ $7A8C label=spr_ball_smash
b $7A8C Ball with Smash
N $7A8C #UDGTABLE { #INVERTMASK($7A8C)#UDGARRAY2,71,3,4,mask=2($7A8F-$7AB1-2-32:$7A8E-$7AB0-2-32){height=36}(spr_ball_smash)#POPS } TABLE#
B $7A8C,1 Width in bytes
B $7A8D,1 Height in pixel rows
B $7A8E,48,4 Bitmap, a mask byte before each image byte
@ $7ABE label=spr_400_point_sign
b $7ABE 400-point sign
N $7ABE #UDGTABLE { #INVERTMASK($7ABE)#UDGARRAY3,71,3,6,mask=2($7AC1-$7AF5-2-48:$7AC0-$7AF4-2-48){height=30}(spr_400_point_sign)#POPS } TABLE#
B $7ABE,1 Width in bytes
B $7ABF,1 Height in pixel rows
B $7AC0,60,6 Bitmap, a mask byte before each image byte
@ $7AFC label=spr_life
b $7AFC Spare life
N $7AFC #UDGTABLE { #INVERTMASK($7AFC)#UDGARRAY2,71,3,4,mask=2($7AFF-$7B01-2-32:$7AFE-$7B00-2-32){height=18}(spr_life)#POPS } TABLE#
B $7AFC,1 Width in bytes
B $7AFD,1 Height in pixel rows
B $7AFE,24,4 Bitmap, a mask byte before each image byte
@ $7B16 label=spr_ball
b $7B16 Ball
N $7B16 #UDGTABLE { #INVERTMASK($7B16)#UDGARRAY2,71,3,4,mask=2($7B19-$7B3B-2-32:$7B18-$7B3A-2-32){height=36}(spr_ball)#POPS } TABLE#
B $7B16,1 Width in bytes
B $7B17,1 Height in pixel rows
B $7B18,48,4 Bitmap, a mask byte before each image byte
@ $7B48 label=spr_ball_shift_1
s $7B48 Ball shifted right by 1 pixel
D $7B48 #R$688B fills this space.
S $7B48,74 Width, height and bitmap
@ $7B92 label=spr_ball_shift_2
s $7B92 Ball shifted right by 2 pixels
D $7B92 #R$688B fills this space.
S $7B92,74 Width, height and bitmap
@ $7BDC label=spr_ball_shift_3
s $7BDC Ball shifted right by 3 pixels
D $7BDC #R$688B fills this space.
S $7BDC,74 Width, height and bitmap
@ $7C26 label=spr_ball_shift_4
s $7C26 Ball shifted right by 4 pixels
D $7C26 #R$688B fills this space.
S $7C26,74 Width, height and bitmap
@ $7C70 label=spr_ball_shift_5
s $7C70 Ball shifted right by 5 pixels
D $7C70 #R$688B fills this space.
S $7C70,74 Width, height and bitmap
@ $7CBA label=spr_ball_shift_6
s $7CBA Ball shifted right by 6 pixels
D $7CBA #R$688B fills this space.
S $7CBA,74 Width, height and bitmap
@ $7D04 label=spr_ball_shift_7
s $7D04 Ball shifted right by 7 pixels
D $7D04 #R$688B fills this space.
S $7D04,74 Width, height and bitmap
@ $7D4E label=spr_bat_normal_shift
s $7D4E Normal bat shifted right by 4 pixels
D $7D4E #R$688B fills this space.
S $7D4E,132 Width, height and bitmap
@ $7DD2 label=spr_bullet_1
b $7DD2 Bullet, frame 1
N $7DD2 #UDGTABLE { #INVERTMASK($7DD2)#UDGARRAY1,71,3,2,mask=2($7DD5:$7DD4)(spr_bullet_1)#POPS } TABLE#
B $7DD2,1 Width in bytes
B $7DD3,1 Height in pixel rows
B $7DD4,16,2 Bitmap, a mask byte before each image byte
@ $7DE4 label=spr_bullet_2
b $7DE4 Bullet, frame 2
N $7DE4 #UDGTABLE { #INVERTMASK($7DE4)#UDGARRAY1,71,3,2,mask=2($7DE7:$7DE6)(spr_bullet_2)#POPS } TABLE#
B $7DE4,1 Width in bytes
B $7DE5,1 Height in pixel rows
B $7DE6,16,2 Bitmap, a mask byte before each image byte
@ $7DF6 label=spr_bullet_blast_1
b $7DF6 Bullet blast, frame 1
N $7DF6 #UDGTABLE { #INVERTMASK($7DF6)#UDGARRAY1,71,3,2,mask=2($7DF9:$7DF8){height=18}(spr_bullet_blast_1)#POPS } TABLE#
B $7DF6,1 Width in bytes
B $7DF7,1 Height in pixel rows
B $7DF8,12,2 Bitmap, a mask byte before each image byte
@ $7E04 label=spr_bullet_blast_2
b $7E04 Bullet blast, frame 2
N $7E04 #UDGTABLE { #INVERTMASK($7E04)#UDGARRAY1,71,3,2,mask=2($7E07:$7E06){height=21}(spr_bullet_blast_2)#POPS } TABLE#
B $7E04,1 Width in bytes
B $7E05,1 Height in pixel rows
B $7E06,14,2 Bitmap, a mask byte before each image byte
@ $7E14 label=spr_bullet_blast_3
b $7E14 Bullet blast, frame 3
N $7E14 #UDGTABLE { #INVERTMASK($7E14)#UDGARRAY1,71,3,2,mask=2($7E17:$7E16)(spr_bullet_blast_3)#POPS } TABLE#
B $7E14,1 Width in bytes
B $7E15,1 Height in pixel rows
B $7E16,16,2 Bitmap, a mask byte before each image byte
@ $7E26 label=spr_bullet_blast_4
b $7E26 Bullet blast, frame 4
N $7E26 #UDGTABLE { #INVERTMASK($7E26)#UDGARRAY1,71,3,2,mask=2($7E29:$7E28)(spr_bullet_blast_4)#POPS } TABLE#
B $7E26,1 Width in bytes
B $7E27,1 Height in pixel rows
B $7E28,16,2 Bitmap, a mask byte before each image byte
@ $7E38 label=spr_bat_normal
b $7E38 Normal bat
N $7E38 #UDGTABLE { #INVERTMASK($7E38)#UDGARRAY4,71,3,8,mask=2($7E3B-$7E81-2-64:$7E3A-$7E80-2-64){height=39}(spr_bat_normal)#POPS } TABLE#
B $7E38,1 Width in bytes
B $7E39,1 Height in pixel rows
B $7E3A,104,8 Bitmap, a mask byte before each image byte
@ $7EA2 label=spr_bat_right
b $7EA2 Right part of the bat during a resize
N $7EA2 #UDGTABLE { #INVERTMASK($7EA2)#UDGARRAY3,71,3,6,mask=2($7EA5-$7ED9-2-48:$7EA4-$7ED8-2-48){height=39}(spr_bat_right)#POPS } TABLE#
B $7EA2,1 Width in bytes
B $7EA3,1 Height in pixel rows
B $7EA4,78,6 Bitmap, a mask byte before each image byte
@ $7EF2 label=spr_bat_left
b $7EF2 Left part of the bat during a resize
N $7EF2 #UDGTABLE { #INVERTMASK($7EF2)#UDGARRAY3,71,3,6,mask=2($7EF5-$7F29-2-48:$7EF4-$7F28-2-48){height=39}(spr_bat_left)#POPS } TABLE#
B $7EF2,1 Width in bytes
B $7EF3,1 Height in pixel rows
B $7EF4,78,6 Bitmap, a mask byte before each image byte
@ $7F42 label=spr_bat_wide
b $7F42 Wide bat
N $7F42 #UDGTABLE { #INVERTMASK($7F42)#UDGARRAY6,71,3,12,mask=2($7F45-$7FAF-2-96:$7F44-$7FAE-2-96){height=39}(spr_bat_wide)#POPS } TABLE#
B $7F42,1 Width in bytes
B $7F43,1 Height in pixel rows
B $7F44,156,6 Bitmap, a mask byte before each image byte
@ $7FE0 label=spr_bat_gun_change_1
b $7FE0 Gun change, frame 1
N $7FE0 #UDGTABLE { #INVERTMASK($7FE0)#UDGARRAY4,71,3,8,mask=2($7FE3-$8029-2-64:$7FE2-$8028-2-64){height=39}(spr_bat_gun_change_1)#POPS } TABLE#
B $7FE0,1 Width in bytes
B $7FE1,1 Height in pixel rows
B $7FE2,104,8 Bitmap, a mask byte before each image byte
@ $804A label=spr_bat_gun_change_2
b $804A Gun change, frame 2
N $804A #UDGTABLE { #INVERTMASK($804A)#UDGARRAY4,71,3,8,mask=2($804D-$8093-2-64:$804C-$8092-2-64){height=39}(spr_bat_gun_change_2)#POPS } TABLE#
B $804A,1 Width in bytes
B $804B,1 Height in pixel rows
B $804C,104,8 Bitmap, a mask byte before each image byte
@ $80B4 label=spr_bat_gun_change_3
b $80B4 Gun change, frame 3
N $80B4 #UDGTABLE { #INVERTMASK($80B4)#UDGARRAY4,71,3,8,mask=2($80B7-$80FD-2-64:$80B6-$80FC-2-64){height=39}(spr_bat_gun_change_3)#POPS } TABLE#
B $80B4,1 Width in bytes
B $80B5,1 Height in pixel rows
B $80B6,104,8 Bitmap, a mask byte before each image byte
@ $811E label=spr_bat_gun_change_4
b $811E Gun change, frame 4
N $811E #UDGTABLE { #INVERTMASK($811E)#UDGARRAY4,71,3,8,mask=2($8121-$8167-2-64:$8120-$8166-2-64){height=39}(spr_bat_gun_change_4)#POPS } TABLE#
B $811E,1 Width in bytes
B $811F,1 Height in pixel rows
B $8120,104,8 Bitmap, a mask byte before each image byte
@ $8188 label=spr_bat_gun
b $8188 Gun bat
N $8188 #UDGTABLE { #INVERTMASK($8188)#UDGARRAY4,71,3,8,mask=2($818B-$81D1-2-64:$818A-$81D0-2-64){height=39}(spr_bat_gun)#POPS } TABLE#
B $8188,1 Width in bytes
B $8189,1 Height in pixel rows
B $818A,104,8 Bitmap, a mask byte before each image byte
@ $81F2 label=spr_bat_gun_shift
s $81F2 Gun bat shifted right by 4 pixels
D $81F2 #R$688B fills this space.
S $81F2,132 Width, height and bitmap
@ $8276 label=unused_8276
u $8276 Unused bytes
B $8276,20,8
@ $828A label=spr_bat_wide_shift
s $828A Wide bat shifted right by 4 pixels
D $828A #R$688B fills this space.
S $828A,184 Width, height and bitmap
@ $8342 label=spr_spark_1
b $8342 Spark, frame 1
N $8342 #UDGTABLE { #INVERTMASK($8342)#UDGARRAY2,71,3,4,mask=2($8345-$8367-2-32:$8344-$8366-2-32){height=33}(spr_spark_1)#POPS } TABLE#
B $8342,1 Width in bytes
B $8343,1 Height in pixel rows
B $8344,44,4 Bitmap, a mask byte before each image byte
@ $8370 label=spr_spark_2
b $8370 Spark, frame 2
N $8370 #UDGTABLE { #INVERTMASK($8370)#UDGARRAY1,71,3,2,mask=2($8373-$8383-2-16:$8372-$8382-2-16){height=30}(spr_spark_2)#POPS } TABLE#
B $8370,1 Width in bytes
B $8371,1 Height in pixel rows
B $8372,20,2 Bitmap, a mask byte before each image byte
@ $8386 label=spr_spark_3
b $8386 Spark, frame 3
N $8386 #UDGTABLE { #INVERTMASK($8386)#UDGARRAY1,71,3,2,mask=2($8389:$8388)(spr_spark_3)#POPS } TABLE#
B $8386,1 Width in bytes
B $8387,1 Height in pixel rows
B $8388,16,2 Bitmap, a mask byte before each image byte
@ $8398 label=spr_spark_4
b $8398 Spark, frame 4
N $8398 #UDGTABLE { #INVERTMASK($8398)#UDGARRAY1,71,3,2,mask=2($839B:$839A){height=18}(spr_spark_4)#POPS } TABLE#
B $8398,1 Width in bytes
B $8399,1 Height in pixel rows
B $839A,12,2 Bitmap, a mask byte before each image byte
@ $83A6 label=spr_spark_5
b $83A6 Spark, frame 5
N $83A6 #UDGTABLE { #INVERTMASK($83A6)#UDGARRAY1,71,3,2,mask=2($83A9:$83A8){height=12}(spr_spark_5)#POPS } TABLE#
B $83A6,1 Width in bytes
B $83A7,1 Height in pixel rows
B $83A8,8,2 Bitmap, a mask byte before each image byte
@ $83B0 label=spr_ufo_1
b $83B0 UFO, frame 1
N $83B0 #UDGTABLE { #INVERTMASK($83B0)#UDGARRAY3,71,3,6,mask=2($83B3-$83E7-2-48:$83B2-$83E6-2-48){height=42}(spr_ufo_1)#POPS } TABLE#
B $83B0,1 Width in bytes
B $83B1,1 Height in pixel rows
B $83B2,84,6 Bitmap, a mask byte before each image byte
@ $8406 label=spr_ufo_2
b $8406 UFO, frame 2
N $8406 #UDGTABLE { #INVERTMASK($8406)#UDGARRAY3,71,3,6,mask=2($8409-$843D-2-48:$8408-$843C-2-48){height=45}(spr_ufo_2)#POPS } TABLE#
B $8406,1 Width in bytes
B $8407,1 Height in pixel rows
B $8408,90,6 Bitmap, a mask byte before each image byte
@ $8462 label=spr_ufo_3
b $8462 UFO, frame 3
N $8462 #UDGTABLE { #INVERTMASK($8462)#UDGARRAY3,71,3,6,mask=2($8465-$8499-2-48:$8464-$8498-2-48)(spr_ufo_3)#POPS } TABLE#
B $8462,1 Width in bytes
B $8463,1 Height in pixel rows
B $8464,96,6 Bitmap, a mask byte before each image byte
@ $84C4 label=spr_ufo_4
b $84C4 UFO, frame 4
N $84C4 #UDGTABLE { #INVERTMASK($84C4)#UDGARRAY3,71,3,6,mask=2($84C7-$852B-2-48:$84C6-$852A-2-48){height=51}(spr_ufo_4)#POPS } TABLE#
B $84C4,1 Width in bytes
B $84C5,1 Height in pixel rows
B $84C6,102,6 Bitmap, a mask byte before each image byte
@ $852C label=spr_ufo_5
b $852C UFO, frame 5
N $852C #UDGTABLE { #INVERTMASK($852C)#UDGARRAY3,71,3,6,mask=2($852F-$8593-2-48:$852E-$8592-2-48){height=54}(spr_ufo_5)#POPS } TABLE#
B $852C,1 Width in bytes
B $852D,1 Height in pixel rows
B $852E,108,6 Bitmap, a mask byte before each image byte
@ $859A label=spr_ufo_6
b $859A UFO, frame 6
N $859A #UDGTABLE { #INVERTMASK($859A)#UDGARRAY3,71,3,6,mask=2($859D-$8601-2-48:$859C-$8600-2-48){height=57}(spr_ufo_6)#POPS } TABLE#
B $859A,1 Width in bytes
B $859B,1 Height in pixel rows
B $859C,114,6 Bitmap, a mask byte before each image byte
@ $860E label=spr_bird_1
b $860E Bird, frame 1
N $860E #UDGTABLE { #INVERTMASK($860E)#UDGARRAY3,71,3,6,mask=2($8611-$8645-2-48:$8610-$8644-2-48){height=45}(spr_bird_1)#POPS } TABLE#
B $860E,1 Width in bytes
B $860F,1 Height in pixel rows
B $8610,90,6 Bitmap, a mask byte before each image byte
@ $866A label=spr_bird_2
b $866A Bird, frame 2
N $866A #UDGTABLE { #INVERTMASK($866A)#UDGARRAY3,71,3,6,mask=2($866D-$86A1-2-48:$866C-$86A0-2-48){height=45}(spr_bird_2)#POPS } TABLE#
B $866A,1 Width in bytes
B $866B,1 Height in pixel rows
B $866C,90,6 Bitmap, a mask byte before each image byte
@ $86C6 label=spr_bird_3
b $86C6 Bird, frame 3
N $86C6 #UDGTABLE { #INVERTMASK($86C6)#UDGARRAY3,71,3,6,mask=2($86C9-$86FD-2-48:$86C8-$86FC-2-48){height=45}(spr_bird_3)#POPS } TABLE#
B $86C6,1 Width in bytes
B $86C7,1 Height in pixel rows
B $86C8,90,6 Bitmap, a mask byte before each image byte
@ $8722 label=spr_bird_4
b $8722 Bird, frame 4
N $8722 #UDGTABLE { #INVERTMASK($8722)#POKES$877B,$30#UDGARRAY3,71,3,6,mask=2($8725-$8759-2-48:$8724-$8758-2-48){height=45}(spr_bird_4)#POPS } TABLE#
B $8722,1 Width in bytes
B $8723,1 Height in pixel rows
B $8724,84,6 Bitmap, a mask byte before each image byte
@ $8778 label=spr_bird_5
b $8778 Bird, frame 5
N $8778 #UDGTABLE { #INVERTMASK($8778)#POKES$877B,$30#UDGARRAY3,71,3,6,mask=2($877B-$87DF-2-48:$877A-$87DE-2-48){height=51}(spr_bird_5)#POPS } TABLE#
B $8778,1 Width in bytes
B $8779,1 Height in pixel rows
B $877A,108,6 Bitmap, a mask byte before each image byte
@ $87E6 label=spr_alien_blast_1
b $87E6 Alien blast, frame 1
N $87E6 #UDGTABLE { #INVERTMASK($87E6)#UDGARRAY2,71,3,4,mask=2($87E9-$880B-2-32:$87E8-$880A-2-32){height=39}(spr_alien_blast_1)#POPS } TABLE#
B $87E6,1 Width in bytes
B $87E7,1 Height in pixel rows
B $87E8,52,4 Bitmap, a mask byte before each image byte
@ $881C label=spr_alien_blast_2
b $881C Alien blast, frame 2
N $881C #UDGTABLE { #INVERTMASK($881C)#UDGARRAY2,71,3,4,mask=2($881F-$8841-2-32:$881E-$8840-2-32){height=39}(spr_alien_blast_2)#POPS } TABLE#
B $881C,1 Width in bytes
B $881D,1 Height in pixel rows
B $881E,52,4 Bitmap, a mask byte before each image byte
@ $8852 label=spr_alien_blast_3
b $8852 Alien blast, frame 3
N $8852 #UDGTABLE { #INVERTMASK($8852)#UDGARRAY2,71,3,4,mask=2($8855-$8877-2-32:$8854-$8876-2-32){height=42}(spr_alien_blast_3)#POPS } TABLE#
B $8852,1 Width in bytes
B $8853,1 Height in pixel rows
B $8854,56,4 Bitmap, a mask byte before each image byte
@ $888C label=spr_alien_blast_4
b $888C Alien blast, frame 4
N $888C #UDGTABLE { #INVERTMASK($888C)#UDGARRAY2,71,3,4,mask=2($888F-$88B1-2-32:$888E-$88B0-2-32)(spr_alien_blast_4)#POPS } TABLE#
B $888C,1 Width in bytes
B $888D,1 Height in pixel rows
B $888E,64,4 Bitmap, a mask byte before each image byte
@ $88CE label=spr_alien_blast_5
b $88CE Alien blast, frame 5
N $88CE #UDGTABLE { #INVERTMASK($88CE)#UDGARRAY2,71,3,4,mask=2($88D1-$8913-2-32:$88D0-$8912-2-32){height=57}(spr_alien_blast_5)#POPS } TABLE#
B $88CE,1 Width in bytes
B $88CF,1 Height in pixel rows
B $88D0,76,4 Bitmap, a mask byte before each image byte
@ $891C label=spr_rocket_1
g $891C Rocket, frame 1, and the Rocket prize
N $891C #UDGTABLE { =h In flight | =h As a prize } { #INVERTMASK($891C)#UDGARRAY3,71,3,6,mask=2($891F-$89B3-2-48:$891E-$89B2-2-48){height=81}(spr_rocket_1)#POPS | #INVERTMASK($891C)#UDGARRAY3,71,3,6,mask=2($891F-$8953-2-48:$891E-$8952-2-48){height=36}(spr_rocket_1_prize)#POPS } TABLE#
N $891C #UDGTABLE { #HTML(<img src="../images/clips/prize-rocket.png" alt="A bat catches the Rocket prize" />) } TABLE#
B $891C,1 Width in bytes
@ $891D label=spr_rocket_1_height
B $891D,1 Height in pixel rows
B $891E,162,6 Bitmap, a mask byte before each image byte
@ $89C0 label=spr_rocket_2
b $89C0 Rocket, frame 2
N $89C0 #UDGTABLE { #INVERTMASK($89C0)#UDGARRAY3,71,3,6,mask=2($89C3-$8A57-2-48:$89C2-$8A56-2-48){height=84}(spr_rocket_2)#POPS } TABLE#
B $89C0,1 Width in bytes
B $89C1,1 Height in pixel rows
B $89C2,168,6 Bitmap, a mask byte before each image byte
@ $8A6A label=spr_prize_smash
b $8A6A Smash prize
N $8A6A #UDGTABLE { #INVERTMASK($8A6A)#UDGARRAY3,71,3,6,mask=2($8A6D-$8AA1-2-48:$8A6C-$8AA0-2-48){height=45}(spr_prize_smash)#POPS } TABLE#
N $8A6A #UDGTABLE { #HTML(<img src="../images/clips/prize-smash.png" alt="A bat catches the Smash prize" />) } TABLE#
B $8A6A,1 Width in bytes
B $8A6B,1 Height in pixel rows
B $8A6C,90,6 Bitmap, a mask byte before each image byte
@ $8AC6 label=spr_prize_kill_aliens
b $8AC6 Kill Aliens prize
N $8AC6 #UDGTABLE { #INVERTMASK($8AC6)#UDGARRAY3,71,3,6,mask=2($8AC9-$8AFD-2-48:$8AC8-$8AFC-2-48){height=45}(spr_prize_kill_aliens)#POPS } TABLE#
N $8AC6 #UDGTABLE { #HTML(<img src="../images/clips/prize-kill-aliens.png" alt="A bat catches the Kill Aliens prize" />) } TABLE#
B $8AC6,1 Width in bytes
B $8AC7,1 Height in pixel rows
B $8AC8,90,6 Bitmap, a mask byte before each image byte
@ $8B22 label=spr_prize_hand
b $8B22 Hand prize
N $8B22 #UDGTABLE { #INVERTMASK($8B22)#UDGARRAY3,71,3,6,mask=2($8B25-$8B59-2-48:$8B24-$8B58-2-48){height=36}(spr_prize_hand)#POPS } TABLE#
N $8B22 #UDGTABLE { #HTML(<img src="../images/clips/prize-hand.png" alt="A bat catches the Hand prize" />) } TABLE#
B $8B22,1 Width in bytes
B $8B23,1 Height in pixel rows
B $8B24,72,6 Bitmap, a mask byte before each image byte
@ $8B6C label=spr_prize_size
b $8B6C Size prize
N $8B6C #UDGTABLE { #INVERTMASK($8B6C)#UDGARRAY3,71,3,6,mask=2($8B6F-$8BA3-2-48:$8B6E-$8BA2-2-48){height=33}(spr_prize_size)#POPS } TABLE#
N $8B6C #UDGTABLE { #HTML(<img src="../images/clips/prize-size.png" alt="A bat catches the Size prize" />) } TABLE#
B $8B6C,1 Width in bytes
B $8B6D,1 Height in pixel rows
B $8B6E,66,6 Bitmap, a mask byte before each image byte
@ $8BB0 label=spr_prize_slow
b $8BB0 Slow prize
N $8BB0 #UDGTABLE { #INVERTMASK($8BB0)#UDGARRAY3,71,3,6,mask=2($8BB3-$8BE7-2-48:$8BB2-$8BE6-2-48){height=45}(spr_prize_slow)#POPS } TABLE#
N $8BB0 #UDGTABLE { #HTML(<img src="../images/clips/prize-slow.png" alt="A bat catches the Slow prize" />) } TABLE#
B $8BB0,1 Width in bytes
B $8BB1,1 Height in pixel rows
B $8BB2,90,6 Bitmap, a mask byte before each image byte
@ $8C0C label=spr_prize_gun
b $8C0C Gun prize
N $8C0C #UDGTABLE { #INVERTMASK($8C0C)#UDGARRAY3,71,3,6,mask=2($8C0F-$8C43-2-48:$8C0E-$8C42-2-48){height=27}(spr_prize_gun)#POPS } TABLE#
N $8C0C #UDGTABLE { #HTML(<img src="../images/clips/prize-gun.png" alt="A bat catches the Gun prize" />) } TABLE#
B $8C0C,1 Width in bytes
B $8C0D,1 Height in pixel rows
B $8C0E,54,6 Bitmap, a mask byte before each image byte
@ $8C44 label=spr_prize_extra_life
b $8C44 Extra life prize
N $8C44 #UDGTABLE { #INVERTMASK($8C44)#UDGARRAY3,71,3,6,mask=2($8C47-$8C7B-2-48:$8C46-$8C7A-2-48){height=39}(spr_prize_extra_life)#POPS } TABLE#
N $8C44 #UDGTABLE { #HTML(<img src="../images/clips/prize-extra-life.png" alt="A bat catches the Extra life prize" />) } TABLE#
B $8C44,1 Width in bytes
B $8C45,1 Height in pixel rows
B $8C46,78,6 Bitmap, a mask byte before each image byte
@ $8C94 label=spr_prize_5000
b $8C94 5000 points prize
N $8C94 #UDGTABLE { #INVERTMASK($8C94)#UDGARRAY3,71,3,6,mask=2($8C97-$8CCB-2-48:$8C96-$8CCA-2-48){height=42}(spr_prize_5000)#POPS } TABLE#
N $8C94 #UDGTABLE { #HTML(<img src="../images/clips/prize-5000.png" alt="A bat catches the 5000 points prize" />) } TABLE#
B $8C94,1 Width in bytes
B $8C95,1 Height in pixel rows
B $8C96,84,6 Bitmap, a mask byte before each image byte
@ $8CEA label=spr_prize_triple_ball
b $8CEA Triple ball prize
N $8CEA #UDGTABLE { #INVERTMASK($8CEA)#UDGARRAY3,71,3,6,mask=2($8CED-$8D21-2-48:$8CEC-$8D20-2-48){height=45}(spr_prize_triple_ball)#POPS } TABLE#
N $8CEA #UDGTABLE { #HTML(<img src="../images/clips/prize-triple-ball.png" alt="A bat catches the Triple ball prize" />) } TABLE#
B $8CEA,1 Width in bytes
B $8CEB,1 Height in pixel rows
B $8CEC,90,6 Bitmap, a mask byte before each image byte
@ $8D46 label=pass_counter
g $8D46 Pass counter
W $8D46,2 Turns of the main loop, the main menu or the high-score page, 0–65535. The rocket flight counts in the low byte only.
@ $8D48 label=random_low
g $8D48 Random numbers
B $8D48,1 First random byte
@ $8D49 label=random_high
B $8D49,1 Second random byte
@ $8D4A label=random_source
@ $8D4A keep
W $8D4A,2 Address of the next byte of the program that feeds the generator
@ $8D4C label=draw_magnets
c $8D4C Draw the round's magnets
D $8D4C Draws every magnet of the layout into the screen buffer, on or off at random. It also records the state and the position of each magnet.
  $8D4C Set the sprite of a magnet that is on to its full height, which takes in the shadow below it.
  $8D51 Find the magnets of the current layout.
  $8D61 Store the number of magnets. Is there one at all?
  $8D69 Start at the first magnet record.
@ $8D6D label=draw_magnet
  $8D6D Start with the magnet on, because only this sprite holds the whole shadow.
  $8D72 Take the place of the sprite from the layout.
  $8D82 Find that place in the screen buffer.
  $8D85 Draw the magnet and its shadow.
  $8D88 Move the stored Y down to the area that acts on the ball. The sprite keeps its place, which the drawer takes from the screen buffer address.
  $8D90 Does the magnet stay on? A random bit decides.
  $8D99 Draw the magnet again, now off.
@ $8DA0 label=draw_magnet_done
  $8DA0 Move the stored X right to the area that acts on the ball. This comes last, because the drawer takes the shift of the sprite from X.
  $8DA8 Go on with the next magnet.
  $8DB1 Cut the sprite below the magnet. The rows there hold only the shadow, which a change of state leaves alone.
  $8DB6
@ $8DB7 label=magnet_count
g $8DB7 Magnet count
B $8DB7,1 Magnets in the round, 0–4
@ $8DB8 label=magnets
g $8DB8 Magnets
D $8DB8 The magnets of the round, 16 bytes per magnet, in the field order of the #R$9AD0(objects in play). A frame of 6 is a magnet that is on and 7 is one that is off. The position is the top left corner of the area that acts on the ball. This corner lies 5 pixels to the right of the corner of the sprite and 5 pixels below it.
B $8DB8,16,8 Magnet 1
B $8DC8,16,8 Magnet 2
B $8DD8,16,8 Magnet 3
B $8DE8,16,8 Magnet 4
@ $8DF8 label=unused_8df8
u $8DF8 Unused bytes
S $8DF8,5
@ $8DFD label=magnet_4_shift_flag
b $8DFD Magnet 4 shift flag
B $8DFD,1 Bit 7 set for a sprite that needs no shift
@ $8DFE label=unused_8dfe
u $8DFE Unused bytes
S $8DFE,8
@ $8E06 label=layout_magnets
w $8E06 Magnet positions by layout
D $8E06 Address of each layout's magnet list, one word per layout in layout order. The magnet list format is the number of magnets, then the X and Y of the top left corner of each sprite, in pixels.
W $8E06,30,2
W $8E24,2 Unused
@ $8E26 label=magnets_layout_15
b $8E26 Magnets of layout 15
B $8E26,1 Number of magnets
B $8E27,4,2 X and Y of each magnet in the #R$8E06(magnet list format)
@ $8E2B label=magnets_layout_14
b $8E2B Magnets of layout 14
B $8E2B,1 Number of magnets
B $8E2C,8,2 X and Y of each magnet in the #R$8E06(magnet list format)
@ $8E34 label=magnets_layout_13
b $8E34 Magnets of layout 13
B $8E34,1 Number of magnets
B $8E35,8,2 X and Y of each magnet in the #R$8E06(magnet list format)
@ $8E3D label=magnets_layout_12
b $8E3D Magnets of layout 12
B $8E3D,1 Number of magnets
B $8E3E,6,2 X and Y of each magnet in the #R$8E06(magnet list format)
@ $8E44 label=magnets_layout_11
b $8E44 Magnets of layout 11
B $8E44,1 Number of magnets
B $8E45,4,2 X and Y of each magnet in the #R$8E06(magnet list format)
@ $8E49 label=magnets_layout_10
b $8E49 Magnets of layout 10
B $8E49,1 Number of magnets
B $8E4A,2,2 X and Y of each magnet in the #R$8E06(magnet list format)
@ $8E4C label=magnets_layout_9
b $8E4C Magnets of layout 9
B $8E4C,1 Number of magnets
B $8E4D,8,2 X and Y of each magnet in the #R$8E06(magnet list format)
@ $8E55 label=magnets_layout_8
b $8E55 Magnets of layout 8
B $8E55,1 Number of magnets
B $8E56,6,2 X and Y of each magnet in the #R$8E06(magnet list format)
@ $8E5C label=magnets_layout_7
b $8E5C Magnets of layout 7
B $8E5C,1 Number of magnets
B $8E5D,4,2 X and Y of each magnet in the #R$8E06(magnet list format)
@ $8E61 label=magnets_layout_6
b $8E61 Magnets of layout 6
B $8E61,1 Number of magnets
B $8E62,6,2 X and Y of each magnet in the #R$8E06(magnet list format)
@ $8E68 label=magnets_layout_5
b $8E68 Magnets of layout 5
B $8E68,1 Number of magnets
@ $8E69 label=magnets_layout_4
b $8E69 Magnets of layout 4
B $8E69,1 Number of magnets
B $8E6A,2,2 X and Y of each magnet in the #R$8E06(magnet list format)
@ $8E6C label=magnets_layout_3
b $8E6C Magnets of layout 3 and layout 1
B $8E6C,1 Number of magnets
@ $8E6D label=magnets_layout_2
b $8E6D Magnets of layout 2
B $8E6D,1 Number of magnets
B $8E6E,2,2 X and Y of each magnet in the #R$8E06(magnet list format)
@ $8E70 label=changed_magnet_low
g $8E70 Changed magnet
D $8E70 Address of the magnet that changed state and is not yet on the screen.
B $8E70,1 Low byte
@ $8E71 label=changed_magnet_high
B $8E71,1 High byte, or 0 for no change
@ $8E72 label=switch_magnet
c $8E72 Switch a random magnet on or off
D $8E72 Switches one magnet of the round, with a sound. The magnet waits as the #R$8E70(changed magnet) until the screen shows it.
  $8E72 Does the round have magnets?
  $8E77 The magnet numbers start at 0, so the last one is one below the count.
@ $8E79 label=pick_magnet
  $8E79 Pick one of four magnets at random. Does the round have it?
@ $8E88 label=reverse_magnet
  $8E88 Find the magnet, at 16 bytes per magnet.
  $8E92 Note it as the magnet to copy to the screen.
  $8E98 Reverse its state.
  $8EA0 Draw it over its old state. The drawer takes the shift from the X of the sprite, which is left of the stored one. It takes the place from the screen buffer address.
  $8EB0
@ $8EB4 label=make_random
c $8EB4 Make the next random numbers
D $8EB4 Makes two new #R$8D48(random bytes) from the old ones and the next byte of the program. The first one also takes in the controls, so the player's moves change the numbers that follow.
N $8EB4 The generator reads one byte after another from a stretch of 8 KB. The stretch holds the objects in play as well as code, so the state of play also changes the numbers. The unused bytes in the stretch count too.
  $8EB4 Fetch the random bytes and the next byte of the program.
  $8EBC Add the program byte, the controls and a constant to the first random byte.
  $8EC5 Add the inverse of the program byte, the low byte of its address and another constant to the second one.
  $8ECC Keep both numbers, because the next two build on them.
  $8ED0 Step to the next byte. The mask leads from the end of the stretch back to its start.
  $8ED8
@ $8ED9 label=controls
g $8ED9 Controls held
B $8ED9,1 Bits 0–4 for right, left, down, up and fire
@ $8EDA label=clear_bytes
c $8EDA Clear bytes
R $8EDA I:HL first address to clear
R $8EDA I:B byte count (0 clears 256)
  $8EDA Is another byte left?
  $8EDF
@ $8EE0 label=background_tiles
w $8EE0 Background tiles
D $8EE0 Address of each background tile, one word per tile. The layouts take the tiles in turn, in the order of this list.
W $8EE0,8,2
@ $8EE8 label=pic_background_2
b $8EE8 Background tile 2
N $8EE8 #UDGTABLE { #UDGARRAY2,,3,2,flip=2($8EEA-$8EFB-1-16)[$8F0C-$8F0F](pic_background_2) } TABLE#
N $8EE8 #UDGTABLE { #HTML(<img src="../images/clips/ground-2.png" alt="Background 2" />) } TABLE#
B $8EE8,2 Width in bytes and height in pixel rows
B $8EEA,32,2 Pixels, from the bottom row up
B $8F0A,2 Width and height in character cells
B $8F0C,4,2 Attributes, from the bottom row up
@ $8F10 label=pic_background_3
b $8F10 Background tile 3
N $8F10 #UDGTABLE { #UDGARRAY2,,3,2,flip=2($8F12-$8F23-1-16)[$8F34-$8F37](pic_background_3) } TABLE#
N $8F10 #UDGTABLE { #HTML(<img src="../images/clips/ground-3.png" alt="Background 3" />) } TABLE#
B $8F10,2 Width in bytes and height in pixel rows
B $8F12,32,2 Pixels, from the bottom row up
B $8F32,2 Width and height in character cells
B $8F34,4,2 Attributes, from the bottom row up
@ $8F38 label=pic_background_4
b $8F38 Background tile 4
N $8F38 #UDGTABLE { #UDGARRAY2,,3,2,flip=2($8F3A-$8F4B-1-16)[$8F5C-$8F5F](pic_background_4) } TABLE#
N $8F38 #UDGTABLE { #HTML(<img src="../images/clips/ground-4.png" alt="Background 4" />) } TABLE#
B $8F38,2 Width in bytes and height in pixel rows
B $8F3A,32,2 Pixels, from the bottom row up
B $8F5A,2 Width and height in character cells
B $8F5C,4,2 Attributes, from the bottom row up
@ $8F60 label=show_round
@ $8F60 keep
c $8F60 Show the player and round numbers
D $8F60 Shows the numbers on a black panel over the playfield. In Double Play, GAME ON takes the place of the player.
  $8F60 Start at the bottom left corner of the panel.
  $8F66 Set the count of pixel rows in the panel.
@ $8F68 label=round_panel_row
  $8F68 Set the count of bytes in a row.
  $8F6A Keep the start of the row.
@ $8F6B label=round_panel_byte
  $8F6B Clear one row.
  $8F70 Go up to the next row.
  $8F77 The rounds count from 0, and the player sees them from 1.
@ $8F7D label=round_to_decimal
  $8F7D Count up to the number in decimal.
  $8F82 Store the tens digit.
  $8F8C Store the units digit.
  $8F92 The players count from 0 too.
  $8F99 Print both lines.
  $8FA1 Is this Double Play?
  $8FA7 Print GAME ON over the line of the player.
@ $8FAD label=msg_round
g $8FAD Round announcement
D $8FAD The player number and the round number, each on its own line of text in the #R$B4EC(line format).
B $8FAD,4 Position, attribute and length
B $8FB1,7 "PLAYER"
@ $8FB8 label=msg_round_player
B $8FB8,1 Player number
B $8FB9,4 Position, attribute and length
B $8FBD,6 "ROUND"
@ $8FC3 label=msg_round_tens
B $8FC3,1 Tens digit of the round number
@ $8FC4 label=msg_round_units
B $8FC4,1 Units digit of the round number
@ $8FC5 label=msg_game_on
b $8FC5 GAME ON message
D $8FC5 A line of text in the #R$B4EC(line format).
B $8FC5,4 Position, attribute and length
B $8FC9,8 "GAME ON"
@ $8FD1 label=msg_high_scores
g $8FD1 High-score table
D $8FD1 The lines of text on the high-score page, in the #R$B4EC(line format): the ranks, the entries and the title. An entry is a score of six decimal digits, three spaces and a name of five characters.
B $8FD1,4 Position, attribute and length of rank 1
B $8FD5,2 Rank 1
B $8FD7,4 Position, attribute and length of rank 2
B $8FDB,2 Rank 2
B $8FDD,4 Position, attribute and length of rank 3
B $8FE1,2 Rank 3
B $8FE3,4 Position, attribute and length of rank 4
B $8FE7,2 Rank 4
B $8FE9,4 Position, attribute and length of rank 5
B $8FED,2 Rank 5
B $8FEF,4 Position, attribute and length of rank 6
B $8FF3,2 Rank 6
B $8FF5,4 Position, attribute and length of rank 7
B $8FF9,2 Rank 7
B $8FFB,4 Position, attribute and length of rank 8
B $8FFF,2 Rank 8
B $9001,4 Position, attribute and length of rank 9
B $9005,2 Rank 9
B $9007,4 Position, attribute and length of rank 10
B $900B,3 Rank 10
B $900E,4 Position, attribute and length of entry 1
B $9012,14,6,3,5 Score and name of entry 1
B $9020,4 Position, attribute and length of entry 2
B $9024,14,6,3,5 Score and name of entry 2
B $9032,4 Position, attribute and length of entry 3
B $9036,14,6,3,5 Score and name of entry 3
B $9044,4 Position, attribute and length of entry 4
B $9048,14,6,3,5 Score and name of entry 4
B $9056,4 Position, attribute and length of entry 5
B $905A,14,6,3,5 Score and name of entry 5
B $9068,4 Position, attribute and length of entry 6
B $906C,14,6,3,5 Score and name of entry 6
B $907A,4 Position, attribute and length of entry 7
B $907E,14,6,3,5 Score and name of entry 7
B $908C,4 Position, attribute and length of entry 8
B $9090,14,6,3,5 Score and name of entry 8
B $909E,4 Position, attribute and length of entry 9
B $90A2,14,6,3,5 Score and name of entry 9
B $90B0,4 Position, attribute and length of entry 10
@ $90B4 label=high_score_10
B $90B4,14,6,3,5 Score and name of entry 10
@ $90C2 label=msg_high_scores_title
B $90C2,4 Position, attribute and length
B $90C6,12,8,4 "HIGH SCORES"
B $90D2,4 Position, attribute and length
B $90D6,12,8,4 Underline
@ $90E2 label=score_as_digits
g $90E2 Score as digits
B $90E2,6 The player's score as six decimal digits, highest first
@ $90E8 label=msg_enter_name
g $90E8 Name entry prompt
D $90E8 The prompt's lines of text in the #R$B4EC(line format), one after another.
B $90E8,4 Position, attribute and length
B $90EC,9,8,1 "PLAYER"
@ $90F5 label=msg_enter_name_player
B $90F5,1 Player number
B $90F6,2 Spaces
B $90F8,4 Position, attribute and length
B $90FC,16,8 "ENTER YOUR NAME."
@ $910C label=enter_high_score
c $910C Enter a high score
D $910C Gives a score that beats the tenth entry its place in the high-score table. The player then spells a five-character name.
N $910C A name can hold the digits, the letters, a full stop, a comma, a space and a dash. Right steps through them in this order and left goes back.
  $910C Keep the interrupts off, because this routine uses #REGiy.
  $910D Start the search at the last entry.
  $9111 Point at the first two digits of the score, and at the place for the six digits.
@ $9119 label=split_score_byte
  $9119 Split each byte into its two digits, one byte each, as in the entries.
  $912A Point at the digits of the score. #REGd holds the rank so far, and starts one past the last rank.
@ $9130 label=compare_entry
  $9130 Set the count of digits to compare.
  $9132 Keep the start of the score and that of the entry.
@ $9136 label=compare_digit
  $9136 Does the score have the higher digit?
  $913E Does the entry have the higher digit?
  $9140 The digits are equal. Go on to the next ones.
@ $9146 label=entry_stays_ahead
  $9146 The entry stays ahead of the score. An equal score also ends here, so the older entry keeps the better rank.
  $914A Is the score still without a rank?
  $914E The rank is final.
@ $9150 label=pass_entry
  $9150 The score takes the rank of this entry. Go up to the entry above.
@ $9155 keep
  $915A Was this the first entry?
@ $915E label=count_lower_entries
  $915E Count the entries that must move down. The last rank has none below it.
@ $9163 ssub=LD DE,msg_high_scores_title-1
  $9163 Start with the ninth entry, which moves over the tenth.
@ $9166 ssub=LD HL,high_score_10-5
@ $9169 label=move_entry_down
  $9169 Move the score and the name.
  $916E Leave out the position, the attribute and the length, so every rank keeps its own place and color on the page.
@ $9179 label=write_entry
  $9179 The search ended one entry above the new one. Go down to it.
  $917E Write the score into the entry.
  $9189 Start the name as an A and four spaces.
  $919B Clear the screen.
  $91A1 Show the page with the new entry.
  $91A4 Print the prompt over the title of the page, with the number of the player.
  $91B4 Keep the address of the whole line, which begins just before the score.
  $91BE Set the count of characters in a name.
@ $91C0 label=name_next_char
  $91C0 Each character starts as an A.
@ $91C3 label=name_read_controls
  $91C3 Wait until the player holds left, right or fire.
  $91CD Is it fire?
  $91D1 Left and right together do nothing.
  $91D5 Is it left?
  $91D9 Right: take the next character. Was the old one the dash?
  $91DF After the dash, start again from the first digit.
@ $91E3 label=name_char_back
  $91E3 Left: take the previous character. Was the old one 0?
  $91E8 Before 0 comes the dash.
@ $91EA label=name_show_char
  $91EA Print the line with the new character.
  $91F5 The sound and the pause set the pace while the player holds a direction.
@ $91FF label=name_enter_char
  $91FF Enter the character. Was it the last one?
  $9206 Show an A in the next place.
@ $9214 label=name_wait_release
  $9214 Wait until the player lets go of fire.
  $921E Go on with the next character.
@ $9221 label=name_done
  $9221 Show the page without the prompt for a while.
@ $9229 label=name_line
g $9229 Name entry line
W $9229,2 Address of the high-score table line that holds the player's new name
@ $922B label=menu_page_attrs
b $922B Page attributes
D $922B The attribute block of each full page: its width and height in character cells, then the attribute.
B $922B,3 Main menu
@ $922E label=high_score_page_attrs
B $922E,3 High-score page
@ $9231 label=draw_page_border
c $9231 Clear the screen and draw a border around it
D $9231 Restarts the #R$8D46(pass counter) as well. The border stays invisible until the caller colors the page.
  $9231 Count the time on the page from 0.
  $9237 Clear the screen.
@ $923D ssub=LD HL,SCREEN_BASE+$17E0
  $923D Start the lines at the left and right sides in the bottom row.
@ $9240 ssub=LD DE,SCREEN_BASE+$17FF
@ $9245 label=draw_side_lines
  $9245 Draw both lines from the bottom up. Each line is two pixels wide.
@ $9254 ssub=LD HL,SCREEN_BASE+$16E0
  $9254 Start the lines at the bottom and the top on the left.
@ $9257 ssub=LD DE,SCREEN_BASE
@ $925E label=draw_end_lines
  $925E Draw both lines from left to right. Each line is two pixels high.
  $926A
@ $926B label=draw_high_scores
c $926B Draw the high-score page
@ $926E keep
  $926E Color the whole page, from its bottom left corner.
  $9277 Print the ranks, the entries and the title.
@ $927F label=show_high_scores
c $927F Show the high-score page
D $927F The 0 key starts the game. Every key but 0 leads back to the main menu, and so does a wait of about ten seconds.
@ $9282 label=high_score_page_loop
  $9282 Does the player press 0? The return starts the game.
  $9289 Does the player press a key at all?
  $9290 Set the length of a short wait.
@ $9292 label=high_score_page_wait
  $9292 Wait before the next look at the keys.
  $9295 Count the turns. After 16,384 of them, go back to the main menu.
  $92A1 Look at the keys again.
@ $92A3 label=score_to_text
c $92A3 Convert a score to digits
R $92A3 I:HL address of the first two digits of the score, with the lower digits in the bytes before it
R $92A3 I:DE address for the six digits, one byte each
  $92A3 Set the count of digit pairs.
@ $92A5 label=split_text_byte
  $92A5 Split each byte into its two digits.
  $92B6
@ $92B7 label=unused_92b7
u $92B7 Unused bytes
S $92B7,6
@ $92BD label=pointer_1_x
g $92BD Menu control pointers
D $92BD Screen position in pixels of each player's control pointer on the main menu: its left edge and its bottom row.
B $92BD,1 X of player 1's pointer
@ $92BE label=pointer_1_y
B $92BE,1 Y of player 1's pointer
@ $92BF label=pointer_2_x
B $92BF,1 X of player 2's pointer
@ $92C0 label=pointer_2_y
B $92C0,1 Y of player 2's pointer
@ $92C1 label=pic_pointer_1
b $92C1 Player 1's control pointer
N $92C1 #UDGTABLE { #UDGARRAY4,,3,4,flip=2,tindex=1($92C3-$92E6-1-32)[$9389x8](pic_pointer_1) } TABLE#
B $92C1,2 Width in bytes and height in pixel rows
B $92C3,64,4 Pixels, from the bottom row up
@ $9303 label=pic_pointer_2
b $9303 Player 2's control pointer
N $9303 #UDGTABLE { #UDGARRAY4,,3,4,flip=2,tindex=1($9305-$9328-1-32)[$9389x8](pic_pointer_2) } TABLE#
B $9303,2 Width in bytes and height in pixel rows
B $9305,64,4 Pixels, from the bottom row up
@ $9345 label=pic_pointer_blank
b $9345 Blank control pointer
D $9345 The main menu draws it over a control pointer to erase it.
N $9345 #UDGTABLE { #UDGARRAY4,,3,4,flip=2($9347-$936A-1-32)[$9389x8](pic_pointer_blank) } TABLE#
B $9345,2 Width in bytes and height in pixel rows
S $9347,64 Pixels, all clear
@ $9387 label=menu_panel_attrs
b $9387 Main menu panel attributes
B $9387,3 Width and height in character cells, then the attribute
@ $938A label=key_a_delay
g $938A Menu key delays
D $938A Turns of the main menu left before it reads the key again, 0–255.
B $938A,1 Delay for the A key
@ $938B label=key_b_delay
B $938B,1 Delay for the B key
@ $938C label=pic_press_a
b $938C PRESS A sign
D $938C Sign above player 1's control pointer on the main menu.
N $938C #UDGTABLE { #UDGARRAY4,,3,4,flip=2,tindex=1($938E-$93B1-1-32)[$9389x8]{y=9}(pic_press_a) } TABLE#
B $938C,2 Width in bytes and height in pixel rows
B $938E,52,4 Pixels, from the bottom row up
@ $93C2 label=pic_press_b
b $93C2 PRESS B sign
D $93C2 Sign above player 2's control pointer on the main menu.
N $93C2 #UDGTABLE { #UDGARRAY4,,3,4,flip=2,tindex=1($93C4-$93E7-1-32)[$9389x8]{y=9}(pic_press_b) } TABLE#
B $93C2,2 Width in bytes and height in pixel rows
B $93C4,52,4 Pixels, from the bottom row up
@ $93F8 label=main_menu
c $93F8 Main menu
D $93F8 Lets the players choose the game mode and their controls, and returns when they start the game. After a time limit, the #R$927F(high-score page) takes over.
D $93F8 #TABLE(default) { =h Key | =h Effect } { 1 | Game for one player } { 2 | Game for two players who take turns } { 3 | Double Play } { A | Next controls for player 1 } { B | Next controls for player 2 } { 0 | Start of the game } TABLE#
N $93F8 #UDGTABLE { #HTML(<img src="../images/clips/main-menu.png" alt="Main menu" />) } TABLE#
  $93F8 Clear both delays, so that the first turn reads the A and B keys.
  $93FE
@ $9401 keep
  $9401 Color the whole screen.
@ $940A keep
  $940A Color the panel inside the border.
@ $9413 keep
  $9413 Draw the signs that name the A and B keys.
@ $941C keep
  $9425 Put the scores of both players into their lines of text.
  $9437 Print every line of the menu.
  $943F Draw the control pointers beside the controls of the players.
@ $9451 label=menu_turn
  $9451 The high-score page takes over after 16,384 turns of this loop. No key restarts the count.
  $945D Make new random numbers on every turn, so the time on the menu changes the numbers that the game gets.
  $9460 Take the present game mode, because its own key does nothing.
  $9464 Read the keys that select a game mode.
  $9469 Is key 1 held? It goes before the other two.
  $946D Is a game for one player already selected?
  $9471 Select a game for one player.
@ $9478 label=menu_key_3
  $9478 Is key 3 held? It goes before key 2.
  $947C Is Double Play already selected?
  $9481 Select Double Play.
@ $9488 label=menu_key_2
  $9488 Is key 2 held?
  $948C Is a game for two players who take turns already selected?
  $948F Select a game for two players who take turns.
@ $9494 label=menu_select_mode
  $9494 Take the new mode as the one to play.
  $9498 The lines of the game modes are 16 pixels apart. Start the flash on the new line, at its first step.
  $94A5 Print the line of the old game mode again, to give it back its own color.
  $94AD Remember the new line for the next change of mode.
@ $94B1 label=menu_key_a
  $94B1 Is the A key ready again?
  $94B7 Count the delay down, and leave the key alone for this turn.
@ $94BD label=menu_read_a
  $94BD Is the A key held?
  $94C5 Give player 1 the next controls. The keyboard follows the last ones.
  $94CE Erase the control pointer.
@ $94D7 ssub=LD A,(pointer_1_y)
  $94D7 Move the pointer down one line.
  $94E0 Below the last line, go back to the first.
@ $94E2 label=menu_move_a
  $94E2 Draw the pointer at its new place.
  $94EE Make a held key wait before it acts again.
  $94F3
@ $94F6 label=menu_key_b
  $94F6 Is the B key ready again?
  $94FC Count the delay down, and leave the key alone for this turn.
@ $9502 label=menu_read_b
  $9502 Is the B key held?
  $950B Give player 2 the next controls, in the order that player 1 has.
  $9514 Erase the control pointer.
  $951D Move the pointer down one line.
  $9526 Below the last line, go back to the first.
@ $9528 label=menu_move_b
  $9528 Draw the pointer at its new place.
  $9534 Make the B key wait too.
  $9539
@ $953C label=menu_flash
  $953C Flash the name of the selected game mode.
  $9542 Start the game if the 0 key is held.
  $954A Otherwise take another turn.
@ $954D label=msg_menu
g $954D Main menu text
D $954D The lines of text on the main menu in the #R$B4EC(line format), one after another.
B $954D,4 Position, attribute and length
B $9551,4 "1 UP"
B $9555,4 Position, attribute and length
B $9559,4 "2 UP"
B $955D,4 Position, attribute and length of player 1's score
@ $9561 label=msg_menu_score_1
B $9561,6 Player 1's score, one character per digit
B $9567,4 Position, attribute and length of player 2's score
@ $956B label=msg_menu_score_2
B $956B,6 Player 2's score, one character per digit
@ $9571 label=msg_1_player
B $9571,4 Position, attribute and length
B $9575,12,8,4 "1 - 1 PLAYER"
@ $9581 label=msg_2_players
B $9581,4 Position, attribute and length
B $9585,13,8,5 "2 - 2 PLAYERS"
@ $9592 label=msg_double_play
B $9592,4 Position, attribute and length
B $9596,15,8,7 "3 - DOUBLE PLAY"
B $95A5,4 Position, attribute and length
B $95A9,14,8,6 "0 - START GAME"
@ $95B7 label=msg_menu_controls
B $95B7,4 Position, attribute and length
B $95BB,8 "KEYBOARD"
B $95C3,4 Position, attribute and length
B $95C7,8 "KEMPSTON"
B $95CF,4 Position, attribute and length
B $95D3,6 "CURSOR"
B $95D9,4 Position, attribute and length
B $95DD,11,8,3 "INTERFACE II"
B $95E8,4 Position, attribute and length
B $95EC,22,8,8,6 "COPYRIGHT HIT PAK 1987"
B $9602,4 Position, attribute and length
B $9606,5 "BATTY"
B $960B,4 Position, attribute and length
B $960F,5 Underline of the title
@ $9614 label=selected_mode_line
g $9614 Selected game mode's line
W $9614,2 Address of the menu line of the selected game mode
@ $9616 label=unused_9616
u $9616 Unused bytes
W $9616,2
@ $9618 label=selected_mode_y
g $9618 Selected game mode's flash
D $9618 Place and progress of the flash that marks the selected game mode on the main menu.
B $9618,1 Y in pixels of the bottom row of the line
@ $9619 label=selected_mode_step
B $9619,1 Step of the flash, 0–15
@ $961A label=unused_961a
u $961A Unused bytes
S $961A,2
@ $961C label=flash_selected_mode
c $961C Flash the selected game mode
R $961C I:DE address of the line's Y, followed by the flash step
  $961C Find the attribute of the first character of the mode's name.
  $9623 Take the attribute for the present step.
  $962E The longest name, DOUBLE PLAY, sets the length.
@ $9631 label=flash_cell
  $9631 Color one character after another.
  $9635 Take a new step on every 32nd turn of the menu.
  $963B Go to the next step. After the last one, start again.
  $9642
@ $9643 label=flash_attrs
b $9643 Game mode flash attributes
D $9643 Attribute of the selected game mode at each step of the flash.
B $9643,8 Black
B $964B,8 Bright white
@ $9653 label=right_side_scores
g $9653 Double Play scorer
B $9653,1 0 if the points go to the left player, any other value if they go to the right player
@ $9654 label=extra_life_scores
b $9654 Extra life scores
D $9654 Scores that earn an extra life, in units of 10,000 points as two decimal digits, lowest first. A byte of $FF ends the list.
B $9654,8
B $965C,1 End of the list
@ $965D label=add_points
c $965D Add points to the score
D $965D In Double Play, the #R$9653(scorer) decides which player gets the points.
R $965D I:BC points as four decimal digits
  $965D Outside Double Play, the points go to the current player.
  $9664 Do the points go to the left player?
  $966A Put the score of the right player and its place on the screen in place of those of the left player.
  $9681 Add the points to the score of the right player.
  $9685 Put the scores and their places back.
@ $969B label=add_player_points
c $969B Add points to the current player's score
D $969B The screen buffer shows the new score on return. A score that reaches the next of the #R$9654(extra life scores) earns a life.
N $969B This routine continues into #R$96FE.
R $969B I:BC points as four decimal digits
  $969B Look for the next target in the list.
@ $96A1 label=find_life_target
  $96A1 Is this target above the score before the new points?
  $96A4 Try the next one.
@ $96A7 label=add_to_score
  $96A7 Keep the target for the test after the sum.
  $96A8 Add the points to the last four digits.
  $96B5 Carry into the first two digits.
  $96BA Does the score reach the target?
  $96BD Show the extra life in the row of lives.
  $96CD Forget the place of this sprite, so that the next one covers only its own place.
  $96D1 Is the row full?
  $96DA Step to the next place in the row.
@ $96DD label=add_score_life
  $96DD Add the life.
  $96E4 Queue the sound of an extra life.
@ $96F2 label=redraw_score
  $96F2 Take the score and its place in the screen buffer.
  $96F9 Mark the score as changed, so that it also reaches the screen.
@ $96FE label=draw_score
c $96FE Draw a score
R $96FE I:HL address of the first two digits of the score, with the lower digits in the bytes before it
R $96FE I:HL' screen buffer address of the first digit
  $96FE Set the count of digit pairs.
@ $9700 label=draw_score_byte
  $9700 Draw the high digit of the byte.
  $9706 Draw the low digit.
  $970E Go on with the next two digits.
  $9711
@ $9712 label=draw_digit
c $9712 Draw one digit of a score
R $9712 I:A digit times 16
R $9712 I:HL' screen buffer address of the digit
R $9712 O:HL' screen buffer address of the next digit
  $9712 Find the pixels of the digit, 16 bytes per digit.
  $9719 The sum runs into the next page.
@ $971A label=set_digit_operands
@ $971A ssub=LD (digit_pixels+1),DE
  $971A Set the address of the pixels.
  $971E Keep the place of the digit.
@ $971F ssub=LD (digit_address+1),HL
  $9722 The background repeats every 16 pixel rows. Take a piece of it from 144 rows farther down, where no brick reaches.
  $9727 Set the count of pixel rows in a digit.
@ $9729 ssub=LD (digit_stack+1),SP
  $9729 The stack pointer reads the pixels, so save it.
@ $972D label=digit_pixels
  $972D The operand holds the address of the pixels.
@ $9730 label=draw_digit_row
  $9730 Combine the background with the mask and the image. This also wipes out the old digit.
  $9736 Go down one row in both places.
@ $9741 label=digit_address
  $9741 The operand holds the place of the digit. The next digit goes one byte to the right.
@ $9745 label=digit_stack
  $9745 The operand holds the saved stack pointer.
  $9749
@ $974A label=show_score
c $974A Show the score on the screen
D $974A Copies the current player's score from the screen buffer to the screen, or both scores in Double Play.
  $974A The screen is up to date after this.
  $974E Is this Double Play?
  $9758 Show both scores.
@ $9767 label=show_one_score
  $9767 Show the score at the left for player 1.
  $9771 Show the score at the right for player 2.
@ $9776 label=find_current_layout
c $9776 Find the round's brick layout
N $9776 This routine continues into #R$9779.
R $9776 O:HL address of the layout's bricks
  $9776 Take the layout of the round.
@ $9779 label=find_layout
c $9779 Find a brick layout
R $9779 I:A layout number, counted from 0
R $9779 O:HL address of the layout's bricks
  $9779 Look up the address of the bricks.
  $9785 Keep it as the current layout.
  $9788
@ $9789 label=layout_bricks_ptr
g $9789 Current brick layout
W $9789,2 Address of the current layout's bricks
@ $978B label=check_pause
c $978B Pause the game
D $978B Any of the 1 to 4 keys stops the game. It goes on when the players press and release one of them again.
  $978B Return at once if no pause key is held.
@ $978F label=pause_first_release
  $978F Wait for the end of the first press.
@ $9794 label=pause_second_press
  $9794 Wait for the second press.
@ $9799 label=pause_second_release
  $9799 Wait for the end of the second press.
  $979E
@ $979F label=read_pause_keys
c $979F Read the pause keys
R $979F O:F zero flag set if none of these keys is held
  $979F Only keys 1 to 4 pause the game.
  $97A6
@ $97A7 label=read_keys
c $97A7 Read keys
R $97A7 I:A high byte of the keyboard port, a clear bit for each half-row to read
R $97A7 O:A bits 0–4 set for the keys held
R $97A7 O:F zero flag set if no key is held
  $97A7 A held key reads as 0, so invert the bits. With several half-rows, a bit stands for one key in each.
  $97AC
@ $97AD label=clear_attrs
@ $97AD ssub=LD (clear_stack+1),SP
c $97AD Clear the screen's attributes
D $97AD Sets black ink on black paper in every attribute, which hides the pixels.
@ $97B1 ssub=LD SP,ATTR_BASE+$0300
  $97AD Keep the stack of the caller.
  $97B1 Each push moves toward the start, so begin at the end.
@ $97B4 keep
  $97B4 #REGb counts the pushes of a run, and #REGc counts the runs. The first run is half as long as the second.
@ $97BC label=clear_pixels
@ $97BC ssub=LD (clear_stack+1),SP
c $97BC Clear the screen's pixels
@ $97C0 ssub=LD SP,ATTR_BASE
  $97BC Keep the stack of the caller.
  $97C0 Start at the end of the pixels.
  $97C3 #REGb counts the pushes of a run, where 0 stands for 256, and #REGc counts the runs.
@ $97C9 label=clear_two_bytes
  $97C9 Clear the area two bytes at a time.
@ $97CF label=clear_stack
  $97CF The operand holds the stack of the caller.
  $97D2
@ $97D3 label=wait_short
c $97D3 Wait
R $97D3 I:D length of the wait in steps of about 1.2 ms, 0 for 256 steps
R $97D3 O:D 0, which gives 256 steps if the caller waits again without a new length
  $97D3 Start a step.
@ $97D5 label=wait_step
  $97D5 Use up the time of the step.
  $97D8 Is another step left?
  $97DB
@ $97DC label=saved_stack
g $97DC Saved stack pointer
W $97DC,2 Stack pointer of the caller while an object is drawn
@ $97DE label=save_backgrounds
c $97DE Save what lies behind every object
D $97DE Saves the clean playfield behind the objects before any of them is in the screen buffer. No saved area therefore holds part of another object.
  $97DE Start with no saved background. The first one follows the count.
@ $97E8 ssub=LD HL,saved_backgrounds+1
@ $97EB label=save_backgrounds_loop
  $97EB Save what lies behind the object in each used slot.
  $97FB Note where the saved backgrounds end. No use of this address was found.
  $97FE
@ $97FF label=backgrounds_end
g $97FF End of the saved backgrounds
W $97FF,2 Address after the last saved background
@ $9801 label=save_background
c $9801 Save what lies behind an object
D $9801 Marks an object below the playfield for removal. For any object that stays, it saves the area of the screen buffer behind the sprite.
D $9801 #TABLE(default) { =h Offset | =h Saved background } { 0–1 | Address in the screen buffer, low byte first } { 2 | Distance of the jump into the row copy, which sets the width } { 3 | Pixel rows, plus 1 } { 4 | Pixels, row by row from the top } TABLE#
R $9801 I:IX address of the object record
R $9801 I:HL address for the saved area
R $9801 O:HL address after the saved area
  $9801 Is the top of the object still on the screen?
  $9808 Mark the object for removal.
@ $980C label=save_unless_leaving
  $980C Save nothing for an object marked for removal.
  $9811 Count one more saved background.
  $9818 Take the width of the sprite. Does the object sit on a character boundary?
  $9822 Off a boundary, the sprite covers one byte more.
@ $9823 label=save_check_edge
  $9823 Does the area reach the right edge of the screen?
  $982C Reduce the width to the bytes from the object to that edge.
@ $9839 label=save_header
  $9839 Store the object's place in the screen buffer.
  $9843 Each byte of width moves the jump back by one LDI. Store the distance and set the jump to it.
@ $984A ssub=LD (save_row_jump+1),A
  $984D Store the rows, plus 1 because the count goes down before the first row.
  $9853 Keep the low byte of the row address in #REGa. #REGc starts at its highest value, so that LDI borrows nothing from the rows in #REGb.
@ $985A label=save_row_copy
  $985A Copy one row. The jump enters this run late enough to copy only the width of the area.
  $986E Move to the next row. The step back returns #REGh to the page of the present row.
  $9875 The next row starts on the next page.
@ $9876 label=save_row_jump
  $9876 Copy every row.
  $9878 Hand back the address for the next saved background.
  $9879
@ $987A label=restore_playfield
c $987A Show the changed magnet and remove the objects
  $987A Is there a changed magnet?
  $9880 The area to copy starts up and to the left of the magnet's stored position.
N $9890 This routine continues into #R$989A.
  $9890 Copy the magnet to the screen.
  $9896 Forget the change, now that the screen shows it.
@ $989A label=restore_backgrounds
c $989A Remove every object from the screen buffer
D $989A Writes the saved backgrounds over the objects, which leaves the clean playfield for the next pass.
  $989A Is there a saved background?
@ $989F ssub=LD HL,saved_backgrounds+1
  $989F Start at the first one.
@ $98A2 label=restore_next
  $98A2 Read the place of the area in the screen buffer.
  $98A7 Set the jump that copies only the width of the area.
@ $98A8 ssub=LD (restore_row_jump+1),A
  $98AC Read the count of pixel rows, plus 1.
  $98AE #REGc starts at its highest value, so that LDI borrows nothing from the rows in #REGb.
  $98B0 Keep the low byte of the row address in #REGa.
@ $98B4 label=restore_area_done
  $98B4 Continue until no saved background is left.
  $98B8
@ $98B9 label=restore_row_copy
  $98B9 Copy one row back, with the width that the jump selects.
  $98CD Move to the next row. The step back returns #REGd to the page of the present row.
  $98D4 The next row starts on the next page.
@ $98D5 label=restore_row_jump
  $98D5 Copy every row.
  $98D7 This background is back in place.
@ $98DA label=row_drawers
w $98DA Row drawers by width
D $98DA Address of the code that draws each sprite width, in bytes. The first eight draw a sprite as it is stored, and the last eight shift it to the right.
W $98DA,16,2 Widths 1 to 8, without a shift
W $98EA,16,2 Widths 1 to 8, with a shift
@ $98FA label=draw_costs
b $98FA Draw cost of each object kind
D $98FA What one object of each kind adds to the draw cost of a pass. Each pair holds the cost on a character boundary, then the cost off it. The pairs run in the order of the #R$7780(sprite sets by kind of object).
B $98FA,2 Bat
B $98FC,2 Ball
B $98FE,2 Playfield item
B $9900,2 Prize or bomb
B $9902,2 Bullet
B $9904,2 Rocket
B $9906,2 Spark
B $9908,2 UFO
B $990A,2 Bird
B $990C,2 Alien blast
B $990E,2 400-point sign
@ $9910 label=draw_object
c $9910 Draw an object in the screen buffer
D $9910 The cost of the sprite counts toward the draw cost of the pass. While a bat holds the Smash prize, a ball takes its Smash sprite here and uses up the time of the prize.
R $9910 I:IX address of the object record
  $9910 Skip an object marked for removal.
  $9916 Is it a ball?
  $991A Does bat 1 hold the Smash prize?
  $9921 Does bat 2 hold the Smash prize?
@ $9928 label=smash_ball
  $9928 Take the Smash sprite. It has no shifted copies, so let the drawer shift it if needed.
  $9930 Smash time runs on every second pass.
  $9936 Every ball in play adds to the time, so three balls use up the prize three times as fast as one.
  $993D Is the time over?
  $9941 Does bat 1 hold the Smash prize?
  $9948 Take the prize away from bat 1.
@ $994D label=smash_end_bat_2
  $994D Does bat 2 hold the Smash prize?
  $9954 Take the prize away from bat 2.
@ $9959 label=reload_ball_kind
  $9959 Fetch the kind of the ball again.
@ $995C label=find_draw_cost
@ $995C ssub=LD HL,draw_costs-2
  $995C Find the costs of this kind. Is the object on a character boundary?
  $996A Off a boundary, the second cost of the pair counts.
@ $996B label=add_draw_cost
  $996B Add the cost to the draw cost of the pass.
  $9972
@ $9975 ssub=LD HL,row_drawers-2
  $9975 The widths start at 1, so the look-up starts one entry early.
  $9978 Draw nothing below the bottom of the screen.
  $997E Compare the lower edge of the sprite with a line near the top. Nothing uses the result.
  $9983 Keep the stack pointer, because the drawers read the sprite with POP.
  $9987 Does the object have a sprite that needs no shift?
  $998F Take the X position of the object.
@ $9992 label=choose_shift
  $9992 The distance from the character boundary is the shift. A sprite that needs no shift counts as 0.
  $9995 Read the width of the sprite. Is the shift 0?
  $9999 The drawers that shift the sprite fill the second half of the list.
  $999B A shifted sprite covers one byte more.
@ $999C label=choose_row_drawer
  $999C Look up the drawer for this width.
@ $99A4 ssub=LD (row_jump+1),HL
N $99A4 The next stores change operands in the drawers. One drawer runs for the whole sprite, so its width and its step need no test inside the loop.
@ $99A7 ssub=LD (shifted_row_jump+1),HL
@ $99AA ssub=LD (shifted_page_jump+1),HL
@ $99AD ssub=LD (first_row_jump+1),HL
  $99A4 Set every jump that starts a row to the drawer.
  $99B0 The height comes after the width.
  $99B1 Set the step from the last byte of a row to the first byte of the next row.
@ $99B4 ssub=LD (shifted_row_step+1),A
@ $99B7 ssub=LD (row_step+1),A
  $99BA Fetch the object's place in the screen buffer.
  $99C1 Take the height as the number of rows. The unshifted drawer counts in #REGb and the shifted one in the shadow #REGa.
  $99C4 Point the stack at the first mask byte.
  $99C6 Does the sprite end on the screen?
  $99CE Set the count of rows so that the sprite ends at the bottom of the screen.
@ $99D5 label=start_first_row
  $99D5 Does the drawer have to shift the sprite?
@ $99DA ssub=ADD A,shift_tables/$100-2
  $99D9 Choose the pair of tables for this shift, one page per table.
@ $99DD ssub=LD (shifted_row_address+1),DE
  $99DD Keep the row address for the #R$9AC0(alternative row step).
  $99E1 Read the first byte behind the sprite.
@ $99E2 label=first_row_jump
  $99E2 The operand holds the address of the code that draws the first byte of a row. Draw the first row.
@ $99E5 label=start_unshifted_row
  $99E5 Pass the place in the screen buffer in #REGhl.
@ $99E6 ssub=LD (row_alt+1),HL
  $99E6 Keep that place for the #R$9A27(alternative row step).
@ $99EB label=draw_unshifted_8
c $99EB Draw a sprite without a shift
D $99EB Draws the rows of a sprite from its left edge to its right edge.
N $99EB One POP reads a mask byte into #REGe and an image byte into #REGd. The mask sets every pixel that belongs to the sprite, and the image then clears the ones that stay blank.
R $99EB I:SP address of the sprite's pixels, a mask byte and an image byte for every eight pixels of a row
R $99EB I:HL screen buffer address
R $99EB I:B rows to draw
  $99EB Draw the eighth byte from the right edge.
@ $99F1 label=draw_unshifted_7
  $99F1 Draw the seventh byte from the right edge.
@ $99F7 label=draw_unshifted_6
  $99F7 Draw the sixth byte from the right edge.
@ $99FD label=draw_unshifted_5
  $99FD Draw the fifth byte from the right edge.
@ $9A03 label=draw_unshifted_4
  $9A03 Draw the fourth byte from the right edge.
@ $9A09 label=draw_unshifted_3
  $9A09 Draw the third byte from the right edge.
@ $9A0F label=draw_unshifted_2
  $9A0F Draw the second byte from the right edge.
@ $9A15 label=draw_unshifted_1
  $9A15 Draw the byte at the right edge.
@ $9A1A label=row_step
  $9A1A Move to the first byte of the next row. The operand holds the step, which depends on the sprite's width.
@ $9A1F label=row_jump
  $9A1F The operand holds the address of the code that draws the first byte of a row. Draw every row.
@ $9A22 label=draw_done
  $9A22 Give the caller its stack back.
  $9A26
@ $9A27 label=row_alt
c $9A27 Alternative row step
D $9A27 Moves to the next row through a stored screen buffer address. No jump to this code was found.
  $9A27 Step from the stored address, and store the new one.
@ $9A2E ssub=LD (row_alt+1),HL
  $9A31 Is another row left? The jump in the #R$9A38(shifted drawer) starts the rows of an unshifted sprite too.
  $9A35 No row is left.
@ $9A38 label=draw_shifted_8
c $9A38 Draw a sprite with a shift
D $9A38 Draws the rows of a sprite and shifts each one to the right on the way.
N $9A38 Each shift has two tables of 256 bytes. The first gives the part of a byte that stays in its column, moved to the right. The second gives the part that spills into the next column.
N $9A38 A mask byte and its image byte touch two columns. They finish the left one and start the right one in #REGa. The next two bytes finish that. Each column therefore takes one read and one write.
R $9A38 I:SP address of the sprite's pixels, a mask byte and an image byte for every eight pixels of a row
R $9A38 I:DE screen buffer address
R $9A38 I:H high byte of the shift table for the sprite's column
R $9A38 I:A first byte behind the sprite
R $9A38 I:A' rows to draw
  $9A38 Draw the eighth byte from the right edge.
@ $9A46 label=draw_shifted_7
  $9A46 Draw the seventh byte from the right edge.
@ $9A54 label=draw_shifted_6
  $9A54 Draw the sixth byte from the right edge.
@ $9A62 label=draw_shifted_5
  $9A62 Draw the fifth byte from the right edge.
@ $9A70 label=draw_shifted_4
  $9A70 Draw the fourth byte from the right edge.
@ $9A7E label=draw_shifted_3
  $9A7E Draw the third byte from the right edge.
@ $9A8C label=draw_shifted_2
  $9A8C Draw the second byte from the right edge.
@ $9A9A label=draw_shifted_1
  $9A9A Draw the byte at the right edge.
  $9AA8 Write the column that takes the last spill.
  $9AA9 Is this the last row?
  $9AAD Move to the first byte of the next row and read it. The operand holds the step, which depends on the sprite's width.
@ $9AAF label=shifted_row_step
@ $9AB3 label=shifted_row_jump
  $9AB3 The operand holds the address of the code that draws the first byte of a row. Draw the next row if it starts on this page.
  $9AB6 The next row starts on the next page.
@ $9AB7 label=shifted_row_next
  $9AB7 Read the first byte behind the row again, now from the right page.
@ $9AB8 label=shifted_page_jump
  $9AB8 The operand holds the same address. Draw the next row.
@ $9ABB label=draw_shifted_done
  $9ABB Give the caller its stack back.
  $9ABF
@ $9AC0 label=shifted_row_alt
c $9AC0 Alternative row step for a shifted sprite
D $9AC0 The counterpart of the #R$9A27(alternative row step) for a sprite drawn with a shift. No jump to this code was found.
  $9AC0 Step from the stored address, and store the new one.
@ $9AC1 label=shifted_row_address
@ $9AC8 ssub=LD (shifted_row_address+1),HL
  $9ACB Take the shift table back and draw the next row.
@ $9AD0 label=obj_ball_1
g $9AD0 Objects in play
D $9AD0 The balls, bullets, bats, alien and rocket of the round, and its prize, bomb or 400-point sign, 22 bytes each. After a lost life, every record except the rocket's holds a spark. #TABLE(default) { =h Offset | =h Field | =h Values } { 0 | Kind | sprite set, or 0 for an empty slot, with bit 7 set for removal } { 1 | Frame | sprite within the set } { 2–3 | X | pixels, then 1/256 pixels } { 4–5 | Y | pixels, then 1/256 pixels } { 6 | Heading | 64 to the full circle } { 7 | Speed | 0–6 } { 8–9 | Sprite size | width in bytes, height in pixel rows } { 10–11 | Place in the screen buffer | high byte, low byte } { 12–13 | Contact size | width and height in pixels } { 14–17 | Last draw | X, Y, sprite width and sprite height } { 18–19 | Animation | frame delay, then last frame and restart frame } { 18–19 of a ball | Side and speed | side and count toward a turn, then count toward the next speed } { 20–21 | Own fields | set by the kind of object } { 20–21 of a spark | Frame time | base duration, then passes left in the frame } TABLE#
B $9AD0,1 Ball 1: kind of object, or 0 for an empty slot
B $9AD1,1 Frame
@ $9AD2 label=obj_ball_1_x
B $9AD2,2 X in pixels, whole part then fraction
B $9AD4,2 Y in pixels, whole part then fraction
@ $9AD6 label=obj_ball_1_heading
B $9AD6,1 Heading, 64 to the full circle
@ $9AD7 label=obj_ball_1_speed
B $9AD7,1 Speed
B $9AD8,2 Sprite width in bytes, height in pixel rows
B $9ADA,2 Screen buffer address, high byte first
B $9ADC,1 Contact width in pixels
B $9ADD,1 Contact height in pixels
B $9ADE,1 X at the last draw
B $9ADF,1 Y at the last draw
B $9AE0,1 Sprite width at the last draw
B $9AE1,1 Sprite height at the last draw, or 0 for none
@ $9AE2 label=obj_ball_1_side
B $9AE2,1 Bit 7 set when the ball belongs to the right side of the playfield, and bits 0–6 count toward a turn
@ $9AE3 label=obj_ball_1_speed_timer
B $9AE3,1 Count toward the next speed increase
@ $9AE4 label=obj_ball_1_hold
B $9AE4,1 Passes left on the bat, or 0 for a free ball
B $9AE5,1 Distance from the bat's left edge while held, and bit 7 set for a sprite that needs no shift
@ $9AE6 label=obj_ball_2
B $9AE6,1 Ball 2: kind of object, or 0 for an empty slot
B $9AE7,1 Frame
B $9AE8,2 X in pixels, whole part then fraction
B $9AEA,2 Y in pixels, whole part then fraction
B $9AEC,1 Heading, 64 to the full circle
@ $9AED label=obj_ball_2_speed
B $9AED,1 Speed
B $9AEE,2 Sprite width in bytes, height in pixel rows
B $9AF0,2 Screen buffer address, high byte first
B $9AF2,1 Contact width in pixels
B $9AF3,1 Contact height in pixels
B $9AF4,1 X at the last draw
B $9AF5,1 Y at the last draw
B $9AF6,1 Sprite width at the last draw
B $9AF7,1 Sprite height at the last draw, or 0 for none
B $9AF8,1 Bit 7 set when the ball belongs to the right side of the playfield, and bits 0–6 count toward a turn
@ $9AF9 label=obj_ball_2_speed_timer
B $9AF9,1 Count toward the next speed increase
B $9AFA,1 Passes left on the bat, or 0 for a free ball
B $9AFB,1 Distance from the bat's left edge while held, and bit 7 set for a sprite that needs no shift
@ $9AFC label=obj_ball_3
B $9AFC,1 Ball 3: kind of object, or 0 for an empty slot
B $9AFD,1 Frame
B $9AFE,2 X in pixels, whole part then fraction
B $9B00,2 Y in pixels, whole part then fraction
B $9B02,1 Heading, 64 to the full circle
@ $9B03 label=obj_ball_3_speed
B $9B03,1 Speed
B $9B04,2 Sprite width in bytes, height in pixel rows
B $9B06,2 Screen buffer address, high byte first
B $9B08,1 Contact width in pixels
B $9B09,1 Contact height in pixels
B $9B0A,1 X at the last draw
B $9B0B,1 Y at the last draw
B $9B0C,1 Sprite width at the last draw
B $9B0D,1 Sprite height at the last draw, or 0 for none
B $9B0E,1 Bit 7 set when the ball belongs to the right side of the playfield, and bits 0–6 count toward a turn
@ $9B0F label=obj_ball_3_speed_timer
B $9B0F,1 Count toward the next speed increase
B $9B10,1 Passes left on the bat, or 0 for a free ball
B $9B11,1 Distance from the bat's left edge while held, and bit 7 set for a sprite that needs no shift
@ $9B12 label=obj_bullet_1
B $9B12,1 Bullet 1: kind of object, or 0 for an empty slot
B $9B13,1 Frame
B $9B14,2 X in pixels, whole part then fraction
B $9B16,2 Y in pixels, whole part then fraction
B $9B18,1 Heading, 64 to the full circle
B $9B19,1 Speed
B $9B1A,2 Sprite width in bytes, height in pixel rows
B $9B1C,2 Screen buffer address, high byte first
B $9B1E,1 Contact width in pixels
B $9B1F,1 Contact height in pixels
B $9B20,1 X at the last draw
B $9B21,1 Y at the last draw
B $9B22,1 Sprite width at the last draw
B $9B23,1 Sprite height at the last draw, or 0 for none
B $9B24,1 Frame delay in bits 6–7, its reload value in bits 4–5
B $9B25,1 Last frame in the high digit, restart frame in the low digit
B $9B26,1 Base duration of a spark's frame, in passes
B $9B27,1 Passes left in a spark's frame, and bit 7 set for a sprite that needs no shift
@ $9B28 label=obj_bullet_2
B $9B28,1 Bullet 2: kind of object, or 0 for an empty slot
B $9B29,1 Frame
B $9B2A,2 X in pixels, whole part then fraction
B $9B2C,2 Y in pixels, whole part then fraction
B $9B2E,1 Heading, 64 to the full circle
B $9B2F,1 Speed
B $9B30,2 Sprite width in bytes, height in pixel rows
B $9B32,2 Screen buffer address, high byte first
B $9B34,1 Contact width in pixels
B $9B35,1 Contact height in pixels
B $9B36,1 X at the last draw
B $9B37,1 Y at the last draw
B $9B38,1 Sprite width at the last draw
B $9B39,1 Sprite height at the last draw, or 0 for none
B $9B3A,1 Frame delay in bits 6–7, its reload value in bits 4–5
B $9B3B,1 Last frame in the high digit, restart frame in the low digit
B $9B3C,1 Base duration of a spark's frame, in passes
B $9B3D,1 Passes left in a spark's frame, and bit 7 set for a sprite that needs no shift
@ $9B3E label=obj_bat_2
B $9B3E,1 Bat 2: kind of object, or 0 for an empty slot
B $9B3F,1 Frame
@ $9B40 label=obj_bat_2_x
B $9B40,2 X in pixels, whole part then fraction
@ $9B42 label=obj_bat_2_y
B $9B42,2 Y in pixels, whole part then fraction
B $9B44,1 Heading, 64 to the full circle
B $9B45,1 Speed
B $9B46,2 Sprite width in bytes, height in pixel rows
B $9B48,2 Screen buffer address, high byte first
B $9B4A,1 Contact width in pixels
B $9B4B,1 Contact height in pixels
B $9B4C,1 X at the last draw
B $9B4D,1 Y at the last draw
B $9B4E,1 Sprite width at the last draw
B $9B4F,1 Sprite height at the last draw, or 0 for none
B $9B50,1 Frame delay in bits 6–7, its reload value in bits 4–5
B $9B51,1 Last frame in the high digit, restart frame in the low digit
@ $9B52 label=obj_bat_2_prize
B $9B52,1 Prize held, or $FF for none. Bit 7 is set for a hold given for a serve
B $9B53,1 Extra distance in pixels between the two parts of the bat in bits 1–4. Bit 0 is set for the wide bat, bit 5 for growth, bit 6 for shrinkage, bit 7 for a bat at rest. Bits 0 and 6 together mark a gun change
@ $9B54 label=obj_bat_1
B $9B54,1 Bat 1: kind of object, or 0 for an empty slot
B $9B55,1 Frame
@ $9B56 label=obj_bat_1_x
B $9B56,2 X in pixels, whole part then fraction
@ $9B58 label=obj_bat_1_y
B $9B58,2 Y in pixels, whole part then fraction
B $9B5A,1 Heading, 64 to the full circle
B $9B5B,1 Speed
B $9B5C,2 Sprite width in bytes, height in pixel rows
B $9B5E,2 Screen buffer address, high byte first
@ $9B60 label=obj_bat_1_width
B $9B60,1 Contact width in pixels
B $9B61,1 Contact height in pixels
B $9B62,1 X at the last draw
B $9B63,1 Y at the last draw
B $9B64,1 Sprite width at the last draw
B $9B65,1 Sprite height at the last draw, or 0 for none
B $9B66,1 Frame delay in bits 6–7, its reload value in bits 4–5
B $9B67,1 Last frame in the high digit, restart frame in the low digit
@ $9B68 label=obj_bat_1_prize
B $9B68,1 Prize held, or $FF for none. Bit 7 is set for a hold given for a serve
B $9B69,1 Extra distance in pixels between the two parts of the bat in bits 1–4. Bit 0 is set for the wide bat, bit 5 for growth, bit 6 for shrinkage, bit 7 for a bat at rest. Bits 0 and 6 together mark a gun change
@ $9B6A label=obj_bat_part
B $9B6A,1 Right part of the bat during a resize: kind of object, or 0 for an empty slot
B $9B6B,1 Frame
@ $9B6C label=obj_bat_part_x
B $9B6C,2 X in pixels, whole part then fraction
B $9B6E,2 Y in pixels, whole part then fraction
@ $9B70 label=obj_bat_part_heading
B $9B70,1 Heading, 64 to the full circle
B $9B71,1 Speed
B $9B72,2 Sprite width in bytes, height in pixel rows
B $9B74,2 Screen buffer address, high byte first
B $9B76,1 Contact width in pixels
B $9B77,1 Contact height in pixels
B $9B78,1 X at the last draw
B $9B79,1 Y at the last draw
B $9B7A,1 Sprite width at the last draw
@ $9B7B label=obj_bat_part_old_rows
B $9B7B,1 Sprite height at the last draw, or 0 for none
B $9B7C,1 No use found
B $9B7D,1 No use found
B $9B7E,1 Base duration of a spark's frame, in passes
B $9B7F,1 Passes left in a spark's frame, and bit 7 set for a sprite that needs no shift
@ $9B80 label=obj_falling
B $9B80,1 Prize, bomb or 400-point sign: kind of object, or 0 for an empty slot
@ $9B81 label=obj_falling_frame
B $9B81,1 Frame
@ $9B82 label=obj_falling_x
B $9B82,2 X in pixels, whole part then fraction
@ $9B84 label=obj_falling_y
B $9B84,2 Y in pixels, whole part then fraction
B $9B86,1 Heading, 64 to the full circle
B $9B87,1 Speed
@ $9B88 label=obj_falling_dims
B $9B88,2 Sprite width in bytes, height in pixel rows
B $9B8A,2 Screen buffer address, high byte first
@ $9B8C label=obj_falling_width
B $9B8C,1 Contact width in pixels
@ $9B8D label=obj_falling_height
B $9B8D,1 Contact height in pixels
B $9B8E,1 X at the last draw
B $9B8F,1 Y at the last draw
B $9B90,1 Sprite width at the last draw
@ $9B91 label=obj_falling_old_rows
B $9B91,1 Sprite height at the last draw, or 0 for none
B $9B92,1 Frame delay in bits 6–7, its reload value in bits 4–5
B $9B93,1 Last frame in the high digit, restart frame in the low digit
B $9B94,1 Prize that a catch gives
B $9B95,1 Bit 7 set for a sprite that needs no shift
@ $9B96 label=obj_alien
B $9B96,1 Alien: kind of object, or 0 for an empty slot
B $9B97,1 Frame
B $9B98,2 X in pixels, whole part then fraction
B $9B9A,2 Y in pixels, whole part then fraction
B $9B9C,1 Heading, 64 to the full circle
B $9B9D,1 Speed
B $9B9E,2 Sprite width in bytes, height in pixel rows
B $9BA0,2 Screen buffer address, high byte first
B $9BA2,1 Contact width in pixels
B $9BA3,1 Contact height in pixels
B $9BA4,1 X at the last draw
B $9BA5,1 Y at the last draw
B $9BA6,1 Sprite width at the last draw
B $9BA7,1 Sprite height at the last draw, or 0 for none
B $9BA8,1 Frame delay in bits 6–7, its reload value in bits 4–5
B $9BA9,1 Last frame in the high digit, restart frame in the low digit
B $9BAA,1 Heading the alien turns toward
B $9BAB,1 Bit 7 set for a sprite that needs no shift
@ $9BAC label=obj_rocket
B $9BAC,1 Rocket: kind of object, or 0 for an empty slot
B $9BAD,1 Frame
@ $9BAE label=obj_rocket_x
B $9BAE,2 X in pixels, whole part then fraction
@ $9BB0 label=obj_rocket_y
B $9BB0,2 Y in pixels, whole part then fraction
B $9BB2,1 No use found
B $9BB3,1 No use found
B $9BB4,2 Sprite width in bytes, height in pixel rows
B $9BB6,2 Screen buffer address, high byte first
B $9BB8,1 Contact width in pixels
B $9BB9,1 Contact height in pixels
B $9BBA,1 X at the last draw
B $9BBB,1 Y at the last draw
B $9BBC,1 Sprite width at the last draw
@ $9BBD label=obj_rocket_old_rows
B $9BBD,1 Sprite height at the last draw, or 0 for none
B $9BBE,1 No use found
B $9BBF,1 No use found
B $9BC0,1 No use found
B $9BC1,1 Bit 7 set for a sprite that needs no shift
@ $9BC2 label=obj_lives
g $9BC2 Lives display
D $9BC2 The next sprite in the row of lives, in the field order of the #R$9AD0(objects in play).
B $9BC2,2 Kind of object and frame
@ $9BC4 label=obj_lives_x
B $9BC4,2 X in pixels, whole part then fraction
B $9BC6,2 Y in pixels, whole part then fraction
B $9BC8,2 Heading and speed
B $9BCA,2 Sprite width in bytes, height in pixel rows
B $9BCC,2 Screen buffer address, high byte first
B $9BCE,2 Contact width and height
B $9BD0,4 X, Y, width and height at the last draw
@ $9BD4 label=obj_score_title
g $9BD4 Score title
D $9BD4 The title over a score, in the field order of the #R$9AD0(objects in play). One title at a time takes this slot.
B $9BD4,2 Kind of object and frame
B $9BD6,2 X in pixels, whole part then fraction
B $9BD8,2 Y in pixels, whole part then fraction
B $9BDA,2 Heading and speed
B $9BDC,2 Sprite width in bytes, height in pixel rows
B $9BDE,2 Screen buffer address, high byte first
S $9BE0,10 The other fields, all 0
S $9BEA,4 Unused
@ $9BEE label=obj_divider
g $9BEE Double Play divider object
D $9BEE The #R$7A2A(divider) between the two halves of the playfield, in the field order of the #R$9AD0(objects in play).
B $9BEE,2 Kind of object and frame
B $9BF0,2 X in pixels, whole part then fraction
B $9BF2,2 Y in pixels, whole part then fraction
B $9BF4,2 Heading and speed
B $9BF6,2 Sprite width in bytes, height in pixel rows
B $9BF8,2 Screen buffer address, high byte first
S $9BFA,10 The other fields, all 0
S $9C04,4 Unused
@ $9C08 label=changed_areas
g $9C08 Changed screen areas
D $9C08 Areas of the screen buffer to copy to the screen, 4 bytes each: Y and X in pixels, width in bytes, height in pixel rows.
S $9C08,28 Room for seven areas
@ $9C24 label=changed_area_count
g $9C24 Changed area count
B $9C24,1 Areas in the list
@ $9C25 label=show_object
c $9C25 Show an object on the screen
D $9C25 Copies one area that covers the object's last and present places from the screen buffer to the screen. It also empties the slot of an object marked for removal.
R $9C25 I:IX address of the object record
  $9C25 Is the object marked for removal?
  $9C2B Empty its slot. The copy still wipes the object off the screen.
@ $9C2F label=show_find_area
  $9C2F Is there a last place?
  $9C38 With no last place, the area is the present place alone.
@ $9C49 label=join_places
  $9C49 Take the left edge of the present place. Is the last place further left?
  $9C51 Start at the last place.
@ $9C52 label=join_right_edges
  $9C52 Work out both right edges. Is the present one further right?
  $9C6C End at the right edge of the last place.
@ $9C6D label=join_tops
  $9C6D Take the top of the present place. Is the last place higher?
  $9C78 Start at the top of the last place.
@ $9C79 label=join_bottoms
  $9C79 Work out both lower edges. Is the present one lower?
  $9C85 End at the lower edge of the present place.
@ $9C86 label=joined_height
  $9C86 The height runs from the higher top to the lower bottom edge.
@ $9C88 label=clip_area
  $9C88 Move the left edge back to a character boundary. Show nothing in the last column, which belongs to the border.
  $9C8F Is the right edge still to the right of the left edge?
  $9C92 The sum went past the last column, so end at the right edge of the screen.
@ $9C94 label=halve_edges
  $9C94 Does the area start in the right half of the screen?
  $9C99 Measure both edges from the middle of the screen, so that the next sum fits in a byte.
@ $9C9D label=area_width
  $9C9D Move the right edge up to a character boundary. The distance between the edges gives the width in bytes.
  $9CAB Keep the present place as the last place for the next pass.
  $9CC3 Is there room below the area on the screen?
  $9CC9 End it at the bottom of the screen.
@ $9CCD label=clip_right_border
  $9CCD Only an area in the right half can reach the right border.
  $9CD1 Does the area end before the right border?
  $9CDC Leave out the columns of the border.
@ $9CE6 label=clip_right_done
  $9CE6 Measure the left edge from the left of the screen again.
@ $9CE8 label=clip_top
  $9CE8 Does the area start below the top border?
  $9CED Leave out the rows of the border, and stop if no row is left.
N $9CF2 This routine continues into #R$9CF4.
  $9CF2 Start at the first row of the playfield.
@ $9CF4 label=show_area
c $9CF4 Copy an area of the screen buffer to the screen
N $9CF4 The screen buffer holds the pixel rows of the screen in order from the top, 32 bytes per row.
R $9CF4 I:H Y in pixels
R $9CF4 I:L X in pixels
R $9CF4 I:B width in bytes, 1–14
R $9CF4 I:C height in pixel rows
  $9CF4 Find the area in the screen buffer and on the screen.
@ $9D06 ssub=LD (area_row_step+1),A
  $9CFF Set the step from the end of one buffer row to the start of the next.
@ $9D0D ssub=LD HL,area_row_step
  $9D09 Each byte of width moves the jump back by one LDI.
@ $9D12 ssub=LD (area_row_jump+1),HL
  $9D15 Set the count of rows in #REGb.
  $9D17 Keep the screen address of the row on the stack.
  $9D18 #REGc counts the copied bytes from 255 down to 0. Past that, LDI borrows from the rows in #REGb. The INC also makes the first jump succeed.
@ $9D1E label=area_row_copy
  $9D1E Copy one row. The jump enters this run late enough to copy only the width of the area.
@ $9D3A label=area_row_step
  $9D3A Move to the next row of the screen buffer.
  $9D3E Move down one pixel row on the screen. Is it in the same character row?
  $9D47 Move down one character row. Does it start the next third of the screen?
  $9D4E Return to the top pixel row of the character.
@ $9D52 label=area_row_done
  $9D52 Count the row.
@ $9D54 label=area_row_jump
  $9D54 Copy every row.
  $9D57 Drop the screen address.
  $9D58
@ $9D59 label=held_prize
g $9D59 Prize held by the bat under the brick
B $9D59,1 Prize code, with bit 7 set for a hold at the serve, or 255 for none
@ $9D5A label=spawn_prize
c $9D5A Spawn a prize from a broken brick
D $9D5A Fills the slot with a random prize at the place of the broken brick, unless the slot is in use. In Double Play the middle column gives none.
  $9D5A Leave while a prize, a bomb or a 400-point sign fills the slot.
  $9D5F In Double Play the middle column belongs to neither side.
@ $9D66 ssub=LD A,(hit_brick_xy+1)
@ $9D6C label=new_prize
  $9D6C Keep the brick and its gap for the caller.
  $9D6F Reserve the slot for a prize.
  $9D77 The fall starts from rest.
@ $9D7D ssub=LD HL,(hit_brick_xy+1)
  $9D7D The prize starts where the brick was.
  $9D86 Note what the bat holds.
  $9D8C In Double Play, a brick on the right half goes by the bat on that side.
@ $9D9E label=init_prize_fields
  $9D9E Give it the frame delay and the frame limits of an animated object.
  $9DA6 It has no old sprite to erase.
  $9DAA Its contact area is as large as a brick.
@ $9DB2 label=pick_prize
  $9DB2 Pick one of the round's prizes with a new random number.
  $9DC0 Pick again if the bat already holds this one.
  $9DC6 Is it Slow?
  $9DCB Is ball 1 in play?
  $9DD1 Pick again if the ball already moves at the lowest speed.
@ $9DD8 label=slow_test_ball_2
  $9DD8 Is ball 2 in play?
  $9DDE Pick again if the ball already moves at the lowest speed.
@ $9DE5 label=slow_test_ball_3
  $9DE5 Is ball 3 in play?
  $9DEB Pick again if the ball already moves at the lowest speed.
@ $9DF2 label=slow_allowed
  $9DF2 Every ball in play is fast enough for Slow.
@ $9DF4 label=triple_test
  $9DF4 Triple ball needs a single ball in play. Pick again if there are more.
@ $9E00 label=extra_life_test
  $9E00 Pick again if it is Extra life and a bat already caught one in this life.
@ $9E0A label=rocket_test
  $9E0A Is it Rocket?
  $9E0F Pick again if a rocket is in play.
  $9E15 From round 7 on, keep it only if the top two bits of the other random byte are clear. One value in four meets that.
@ $9E23 label=gun_test
  $9E23 Is it Gun?
  $9E27 In Double Play, pick again if either bat holds Gun.
@ $9E3C label=accept_prize
  $9E3C Accept the prize. Each prize has a frame of its own, in the order of the codes.
  $9E43
  $9E46 Give the caller the brick and the gap back.
  $9E49
@ $9E4A label=round_prizes
g $9E4A Prizes of the current round
D $9E4A Sixteen prize codes, one per byte, for a random pick.
B $9E4A,16,8 Prize codes
@ $9E5A label=unused_prizes_1
b $9E5A Unused prize list
D $9E5A Sixteen prize codes, one per byte.
B $9E5A,1 Size
B $9E5B,1 Gun
B $9E5C,1 Triple ball
B $9E5D,1 Hand
B $9E5E,1 Slow
B $9E5F,1 Extra life
B $9E60,1 Rocket
B $9E61,1 Triple ball
B $9E62,1 Gun
B $9E63,1 Hand
B $9E64,1 Size
B $9E65,1 Slow
B $9E66,1 Size
B $9E67,1 Hand
B $9E68,1 Gun
B $9E69,1 Triple ball
@ $9E6A label=early_prizes
b $9E6A Prizes of rounds 1 to 6
D $9E6A Sixteen prize codes, one per byte.
B $9E6A,1 Size
B $9E6B,1 Gun
B $9E6C,1 Triple ball
B $9E6D,1 Hand
B $9E6E,1 Slow
B $9E6F,1 Extra life
B $9E70,1 Rocket
B $9E71,1 Smash
B $9E72,1 5000 points
B $9E73,1 Kill Aliens
B $9E74,1 Size
B $9E75,1 Slow
B $9E76,1 Size
B $9E77,1 Hand
B $9E78,1 Gun
B $9E79,1 Triple ball
@ $9E7A label=unused_prizes_2
b $9E7A Unused prize list
D $9E7A Sixteen prize codes, one per byte.
B $9E7A,1 Size
B $9E7B,1 Gun
B $9E7C,1 Triple ball
B $9E7D,1 Hand
B $9E7E,1 Slow
B $9E7F,1 Extra life
B $9E80,1 Rocket
B $9E81,1 Triple ball
B $9E82,1 Gun
B $9E83,1 Hand
B $9E84,1 Size
B $9E85,1 Slow
B $9E86,1 Size
B $9E87,1 Hand
B $9E88,1 Gun
B $9E89,1 Triple ball
@ $9E8A label=late_prizes
b $9E8A Prizes from round 7 on
D $9E8A Sixteen prize codes, one per byte.
B $9E8A,1 Size
B $9E8B,1 Gun
B $9E8C,1 Triple ball
B $9E8D,1 Hand
B $9E8E,1 Triple ball
B $9E8F,1 Size
B $9E90,1 Rocket
B $9E91,1 Smash
B $9E92,1 5000 points
B $9E93,1 Kill Aliens
B $9E94,1 Size
B $9E95,1 Hand
B $9E96,1 Size
B $9E97,1 Triple ball
B $9E98,1 Gun
B $9E99,1 Hand
@ $9E9A label=unused_prizes_3
b $9E9A Unused prize list
D $9E9A Sixteen prize codes, one per byte.
B $9E9A,1 Size
B $9E9B,1 Gun
B $9E9C,1 Triple ball
B $9E9D,1 Hand
B $9E9E,1 Triple ball
B $9E9F,1 Size
B $9EA0,1 Rocket
B $9EA1,1 Triple ball
B $9EA2,1 Gun
B $9EA3,1 Hand
B $9EA4,1 Size
B $9EA5,1 Hand
B $9EA6,1 Size
B $9EA7,1 Triple ball
B $9EA8,1 Gun
B $9EA9,1 Hand
@ $9EAA label=spawn_alien
c $9EAA Send in an alien
D $9EAA Starts an alien at the top of the screen once few bricks are left, unless one is there already. Layout 5 never gets one, and the Kill Aliens prize keeps them out for as long as a bat holds it.
  $9EAA Is this layout 5?
  $9EB0 Does a bat hold the Kill Aliens prize?
  $9EBC Are there still too many bricks to break?
  $9EC2 Is there an alien, or the blast of one?
  $9EC7 Clear what the last alien left.
  $9ED1 The round decides which alien comes. The first round is a bird's, and the two kinds take turns. Is it a bird's round?
  $9EDA Take the properties of a UFO.
@ $9EDD label=spawn_set_fields
  $9EDD Set the kind. There is no old sprite to erase.
  $9EE5 Copy the frame delay and the frame limits.
  $9EEF Copy the contact size.
  $9EF9 Copy the speed.
  $9EFE Start with the first frame, at the top edge of the screen.
  $9F06 Pick one of the start places at random.
  $9F15 The alien heads straight down. Its target heading is the same, so its first turn picks a new target.
  $9F1D No glide is under way.
  $9F23
@ $9F27 label=alien_start_x
b $9F27 Start places of an alien
D $9F27 Four X coordinates in pixels, one per byte, for a random pick.
B $9F27,4,1 X coordinate in pixels
@ $9F2B label=bird_properties
b $9F2B Alien properties
D $9F2B Two records of six bytes: kind of object, frame delay, frame limits, contact width in pixels, contact height in pixels and speed.
B $9F2B,6,6 Bird, for odd round numbers on the screen
@ $9F31 label=ufo_properties
B $9F31,6,6 UFO, for even round numbers on the screen
@ $9F37 label=clear_object
c $9F37 Clear an object record
R $9F37 I:HL address of the object record
  $9F37 Clear every field, which leaves the slot empty.
@ $9F3E label=object_handlers
w $9F3E Object handlers
D $9F3E One handler address per kind of object, the bat first. The third kind covers the magnets, the lives, the score titles and the divider, which never run a handler.
  $9F42,2 Unused
@ $9F54 label=handle_object
@ $9F54 ssub=LD HL,object_handlers-2
c $9F54 Run the handler of an object
R $9F54 I:IX address of the object record
  $9F54 Look up the handler for this kind of object. The kind numbers start at 1, so the look-up starts one entry early. The addition drops the mark for removal.
  $9F62 The handler returns to the caller.
@ $9F63 label=handle_nothing
c $9F63 Leave the bat to its own call
D $9F63 The object loop does nothing for a bat.
@ $9F64 label=handle_bat
c $9F64 Move the bat and run its gun
D $9F64 Moves the bat, and carries out a change of its size or its gun. The bat can also fire, and it kills an alien that it touches.
N $9F64 #UDGTABLE { #INVERTMASK($7E38)#UDGARRAY4,71,3,8,mask=2($7E3B-$7E81-2-64:$7E3A-$7E80-2-64){height=39}(*gun_change_1)#POPS#INVERTMASK($7FE0)#UDGARRAY4,71,3,8,mask=2($7FE3-$8029-2-64:$7FE2-$8028-2-64){height=39}(*gun_change_2)#POPS#INVERTMASK($804A)#UDGARRAY4,71,3,8,mask=2($804D-$8093-2-64:$804C-$8092-2-64){height=39}(*gun_change_3)#POPS#INVERTMASK($80B4)#UDGARRAY4,71,3,8,mask=2($80B7-$80FD-2-64:$80B6-$80FC-2-64){height=39}(*gun_change_4)#POPS#INVERTMASK($811E)#UDGARRAY4,71,3,8,mask=2($8121-$8167-2-64:$8120-$8166-2-64){height=39}(*gun_change_5)#POPS#INVERTMASK($8188)#UDGARRAY4,71,3,8,mask=2($818B-$81D1-2-64:$818A-$81D0-2-64){height=39}(*gun_change_6)#POPS#FRAMES(gun_change_1,100;gun_change_2,16;gun_change_3,16;gun_change_4,16;gun_change_5,16;gun_change_6,100;gun_change_5,16;gun_change_4,16;gun_change_3,16;gun_change_2,16)(spr_bat_gun_change) } TABLE#
R $9F64 I:IX address of the bat record
  $9F64 Does the heading of the bat's right part equal the width of a normal bat?
@ $9F6F label=bat_start_cost
  $9F6F Start the draw cost total of the pass.
  $9F72 Set the #R$9653(scorer) by the side of the bat.
  $9F7A Is left held?
  $9F85 Step to the left.
@ $9F87 label=bat_test_right
  $9F87 Is right held?
  $9F8B Step to the right. Both directions together cancel out.
@ $9F8D label=bat_store_x
  $9F8D Move the bat to its new place.
  $9F90 Kill an alien that the bat touches.
  $9F93 A bat with a gun that opens or closes keeps its size.
  $9FA0 A bat at rest, normal or wide, keeps its size.
  $9FAC Does the bat shrink? If so, resize it at once.
  $9FB1 Growth waits until the gun is closed.
@ $9FB8 label=bat_resize
  $9FB8 A resize draws the bat as two parts that slide over each other. The bat itself becomes the left part.
  $9FC5 Does the bat grow or shrink? Each size step takes two passes, one odd and one even.
  $9FCE Growth moves the left end on odd passes only.
  $9FD2 Move the left end one pixel out.
@ $9FD5 label=bat_grow_step
  $9FD5 Keep the bat between the walls.
  $9FD8 Place the right part. Its distance from the left part grows with the extra width.
  $9FE6 An odd pass ends here.
  $9FE9 An even pass makes the bat two pixels wider.
  $9FEF Count the extra width. Is the bat at its full width?
  $9FF8 Not yet. Store the count with the growth mark.
  $9FFB
@ $9FFC label=bat_grow_done
  $9FFC The bat is now a wide bat at rest.
@ $A006 label=bat_shrink
  $A006 Shrinkage moves the left end on odd passes only.
  $A00A Move the left end one pixel in.
@ $A00D label=bat_shrink_step
  $A00D Keep the bat between the walls.
  $A010 Place the right part. Its distance from the left part falls with the extra width.
  $A01E An odd pass ends here.
  $A021 An even pass makes the bat two pixels narrower.
  $A027 Count the extra width down. Is the bat back at its normal width?
  $A02C Not yet. Store the count with the shrink mark.
  $A031
@ $A032 label=bat_shrink_done
  $A032 The bat is now a normal bat at rest.
@ $A03A label=bat_resize_done
  $A03A Remove the right part, because one sprite draws the whole bat again.
  $A042 Align the bat to half a character cell, because a bat at rest has ready sprites for these two positions only.
  $A04B Pick the sprite from the position and the width.
  $A05C Set the sprite width in bytes. A wide bat takes two more.
  $A062
@ $A063 label=bat_keep_size
  $A063 Keep the bat between the side walls.
  $A069 Is a gun change due or under way?
  $A070 Test the right wall again, to no effect.
  $A075 Does the gun change already run?
  $A079 Is this an odd pass? The animation runs only on those.
  $A07D
@ $A080 label=gun_change_sound
N $A080 #HTML(#SERVE#POKES$A85F,1#LEADIN($BB36)#AUDIO(sim=1,start=$6200,stop=$A09B,cmio=1,vol=25)(gun_change_sound.wav)#POPS)
  $A080 Play one step of the sound of the gun change.
  $A08B Does the gun open?
  $A094 The gun is closed once the animation is back at the normal bat.
@ $A098 label=gun_open_test
  $A098 The gun is open once the animation reaches the gun bat.
@ $A09B label=gun_change_done
  $A09B Does the bat still have to grow?
  $A0A1 Start the growth. It begins one size step ahead, and its last step makes up the lost width.
  $A0A8
@ $A0A9 label=gun_change_rest
  $A0A9 The bat is at rest again.
@ $A0B2 label=gun_change_start
  $A0B2 Mark the bat for a gun change.
  $A0C2 Does the gun open or close?
  $A0C5 Let the gun close. Its frames end at the normal bat.
  $A0D2
@ $A0D3 label=gun_open_start
  $A0D3 Let the gun open. Its frames end at the gun bat.
  $A0E0
@ $A0E1 label=bat_pick_sprite
  $A0E1 Pick the sprite from the bat's width and from its position within a character cell.
  $A0F4 Does the bat hold the Gun prize?
  $A0F9 Switch to the gun bat.
  $A101 Count down to the next bullet. Is the time up?
  $A108 Not yet. Store the time left.
  $A10B
@ $A10C label=gun_test_fire
  $A10C Is fire held?
  $A112 Is bullet 1 free?
  $A11C Is bullet 2 free? With both in flight, the gun does not fire.
@ $A125 label=gun_fire_bullet
  $A125 Put the bullet above the middle of the bat.
  $A145 The next bullet waits for the 12th pass from now, unless a bullet ends sooner. The lowest bit flips with each bullet and does not change that time.
  $A150 Queue the sound of the bullet.
  $A15F
@ $A160 label=gun_cooldown
g $A160 Gun cooldown
B $A160,1 Passes to skip before the next bullet in bits 1–7. Bit 0 flips with each bullet
@ $A161 label=read_bat_1_controls
c $A161 Read the controls of bat 1
D $A161 Reads A and D for left, S and F for right, and Caps Shift to V and Q to T for fire. This holds when both players of Double Play use the keyboard, and in every other case the current player's control type applies.
  $A161 Is this Double Play?
  $A169 Does player 1 use the keyboard?
  $A170 Does player 2 use the keyboard?
  $A177 Is S or F held?
  $A181 Note that right is held.
@ $A183 label=left_keys_left
  $A183 Is A or D held?
  $A18C Note that left is held.
@ $A18E label=left_keys_fire
  $A18E Is any key from Caps Shift to V or from Q to T held?
  $A197 Note that fire is held.
@ $A199 label=left_keys_done
  $A199 Hand left, right and fire to the caller.
  $A19D
@ $A19E label=read_bat_2_controls
c $A19E Read the controls of bat 2
D $A19E Reads J and L for left, K and Enter for right, and B to Space and Y to P for fire. This holds when both players of Double Play use the keyboard, and in every other case the player's own control type applies.
R $A19E I:A control type of player 2, 0 for keyboard, 1 for Kempston, 2 for Cursor, 3 for Interface II
  $A19E Does player 2 use a joystick?
  $A1A1 Is this Double Play?
  $A1AB Does player 1 use the keyboard? If not, player 2 has all of it.
  $A1B4 Is K or Enter held?
  $A1BE Note that right is held.
@ $A1C0 label=right_keys_left
  $A1C0 Is J or L held?
  $A1C9 Note that left is held.
@ $A1CB label=right_keys_fire
  $A1CB Is any key from B to Space or from Y to P held?
  $A1D4 Note that fire is held.
@ $A1D6 label=right_keys_done
  $A1D6 Hand left, right and fire to the caller.
  $A1DA
@ $A1DB label=read_player_controls
c $A1DB Read the controls of the current player
D $A1DB Reads the control type that the current player chose in the menu. #TABLE(default) { =h Controls | =h Left | =h Right | =h Fire } { Keyboard | A, D, G, J or L | S, F, H, K or Enter | any key of the Q row or the Caps Shift row } { Kempston | stick left | stick right | button } { Cursor | 5 | 8 | 0 } { Interface II | 6 | 7 | 0 } TABLE#
  $A1DB Take the control type of the current player.
@ $A1DE label=read_controls
  $A1DE Pick the reader for the control type. Interface II is the last case.
@ $A1EC label=read_kempston
  $A1EC Kempston already has the bits in the order that the game uses.
@ $A1F4 label=read_interface_ii
  $A1F4 Interface II: shift the keys in, one at a time. Key 6 goes in before key 7, because its bit, left, is the higher one.
  $A20A A held key reads as 0, so invert the bits.
@ $A210 label=read_cursor
  $A210 Cursor: take key 7, up, from its own bit.
  $A21A Move keys 8 and 6, right and down, to their bits.
  $A222 Move key 0, fire, to its bit.
  $A229 Take key 5, left, from the other half of the row.
  $A233 A held key reads as 0, so invert the bits. Bits 5–7 end up set.
@ $A238 label=read_keyboard
  $A238 Keyboard: is S, F, H, K or Enter held?
  $A24C Note that right is held.
@ $A24E label=keyboard_left
  $A24E Is A, D, G, J or L held?
  $A260 Note that left is held.
@ $A262 label=keyboard_fire
  $A262 Is any key of the Q row or the Caps Shift row held?
  $A269 Note that fire is held.
@ $A26B label=store_controls
  $A26B Hand left, right and fire to the caller.
  $A26F
@ $A270 label=ball_1_magnet
g $A270 Magnet state of each ball
D $A270 One record of four bytes per ball.
D $A270 #TABLE(default) { =h Offset | =h Content } { 0 | Passes before a magnet can act on the ball again } { 1 | Turn per pass, 1 for clockwise, 255 for counterclockwise, 0 for a ball that no magnet steers } { 2 | Exit heading, which the ball takes when the magnet lets go } { 3 | Offset of the magnet in #R$8DB8(the magnets of the round) } TABLE#
B $A270,4,4 Ball 1
@ $A274 label=ball_2_magnet
B $A274,4,4 Ball 2
@ $A278 label=ball_3_magnet
B $A278,4,4 Ball 3
@ $A27C label=ball_magnet_ptr
g $A27C Magnet state of the ball in progress
W $A27C,2 Address of the ball's magnet state
@ $A27E label=handle_ball
c $A27E Move a ball
D $A27E Moves a free ball, or keeps a held ball on its bat. A ball below the playfield leaves play.
R $A27E I:IX address of the ball record
  $A27E Points that the ball earns go to the side it belongs to.
  $A286 Count the ball for the pass.
@ $A28D ssub=LD (split_source+2),IX
  $A28D Remember the ball, in case the Triple ball prize splits it.
  $A291 Is this ball 1?
  $A29F Is this ball 2?
  $A2AA Only ball 3 is left.
@ $A2AD label=ball_test_pause
  $A2AD Keep the magnet state of this ball at hand.
  $A2B1 Is the pause after the last magnet over?
  $A2B7 Count down the pause. No magnet acts on the ball in this pass.
@ $A2BB label=ball_test_magnet
  $A2BB Does a magnet steer the ball?
N $A2C0 A magnet bends the path into a circle. The heading turns by one step of 64 per pass, always the same way, for as long as the ball overlaps the magnet.
  $A2C0 Turn the heading one step along the circle.
  $A2C8 Exit heading = the turned heading, rounded to the nearest multiple of four.
  $A2CF Does the exit heading miss all four axes? Then it stands.
  $A2D3 A ball never leaves along an axis. Is the turned heading on the counterclockwise side of the axis?
  $A2D9 It is on the axis or on its clockwise side, so exit at the next ball heading clockwise.
@ $A2DD label=ball_exit_counterclock
  $A2DD Exit at the next ball heading counterclockwise.
@ $A2DF label=ball_store_exit
  $A2DF Store the corrected exit heading.
@ $A2E2 label=ball_steer
  $A2E2 Take the exit heading and the offset of the magnet that steers the ball.
  $A2E5 Set the exit heading aside.
  $A2E6 Find the record of the magnet.
  $A2EF Is the magnet off by now?
  $A2F5 Is the ball clear of the magnet?
  $A2FA Move the ball along the circle. A wall stops it here and reflects nothing.
  $A302 Test the bats, the bricks and the alien with the exit heading in place of the turned one.
  $A30E Did a hit change the heading? Then the circle goes on from the new heading.
  $A315 No hit changed the heading, so take the turned one back.
  $A318
@ $A319 label=ball_leave_magnet
  $A319 The magnet lets go. Start the pause that keeps every magnet off the ball.
  $A321 Leave on the exit heading.
@ $A328 label=ball_find_magnet
  $A328 Does the round have magnets?
  $A32F Start at the first magnet of the round.
@ $A334 label=ball_magnet_loop
  $A334 Skip a magnet that is off.
  $A33A Does the ball overlap this magnet?
@ $A341 label=ball_next_magnet
  $A341 Try the next magnet. After the last one, no magnet takes the ball.
@ $A34A label=ball_enter_magnet
  $A34A Work out which magnet took the ball.
  $A354 Clear the pause.
N $A359 The ball turns toward the side the magnet is on. For a move to the right, that is counterclockwise under the magnet and clockwise over it. A move to the left swaps the two.
  $A359 Does the ball move to the right?
  $A367 It moves to the left, so swap the turn.
@ $A369 label=ball_magnet_side
  $A369 Is the top of the ball more than four pixels below the top of the magnet's area?
  $A375 It is not, so swap the turn.
@ $A379 label=ball_store_turn
  $A379 Store the turn and the magnet. The circle starts with the next pass.
@ $A37F label=ball_test_hold
  $A37F Does a bat hold the ball?
  $A386 Count down the hold. Does it run out?
  $A38C Outside Double Play only bat 1 can hold a ball.
  $A393 Is the ball clearly in the right half? Then bat 2 holds it.
  $A39A Is it in the left half? Then bat 1 holds it.
  $A39E In the strip between, a ball near the left end of its bat is on bat 2.
@ $A3A7 label=ball_on_bat_1
  $A3A7 Does the player of bat 1 press fire?
  $A3AE Did bat 1 lose the Hand prize? Its hold for a serve counts as the prize.
  $A3B7 Take the X of bat 1, which the ball follows.
@ $A3BA label=ball_follow_bat
  $A3BA Keep the ball at the same distance from the left end of the bat, just on top of it.
  $A3C8 Keep the ball inside the walls.
  $A3CB Skip the hit tests while a bat holds the ball.
@ $A3CE label=ball_leave_bat_1
  $A3CE End the hold. The height has no effect, because the release sets it again.
  $A3D6 Does bat 1 hold a prize?
  $A3DC It holds none. End the hold for a serve, if there was one.
@ $A3E1 label=ball_release
N $A3E1 Heading = 36 + the distance of the ball from the left end of the bat. A ball leaves flat to the left from the left end, steep from the middle and flat to the right from the right end.
  $A3E1 Work out the heading. Is it straight up?
  $A3EC A ball never leaves a bat straight up, so lean it to the right.
@ $A3EE label=ball_release_go
  $A3EE Send the ball off from just above the bat.
  $A3FD Restart the count toward a turn. The side stays.
  $A405 Queue the sound of the release.
@ $A417 label=ball_on_bat_2
  $A417 Does the player of bat 2 press fire?
  $A41E Did bat 2 lose the Hand prize? Its hold for a serve counts as the prize.
  $A427 Take the X of bat 2, which the ball follows.
@ $A42C label=ball_leave_bat_2
  $A42C End the hold. The height has no effect, because the release sets it again.
  $A434 Does bat 2 hold a prize?
  $A43A It holds none. End the hold for a serve, if there was one.
@ $A441 label=ball_free
N $A441 Two counts run while neither a bat nor a magnet holds the ball. The first changes the angle of the ball after 508 passes. A bat, a broken brick or a killed alien restarts it. The second raises the speed every 1,184 passes.
  $A441 Only every fourth pass counts.
  $A449 Count toward a turn. Is the count full?
  $A456 Restart the count. The side stays.
  $A45E Turn clockwise to the next of the three ball headings in this quarter of the circle. Was it the last?
  $A467 Go back to the first of the three.
@ $A469 label=ball_store_heading
  $A469 Put the new angle into the same quarter.
@ $A473 label=ball_count_speed
  $A473 The speed count takes only every eighth pass.
  $A478 Count toward the next speed. Is the count full?
  $A482 Restart the count. Is the ball at its top speed?
  $A48C Raise the speed by about one pixel per pass.
@ $A490 label=ball_move
  $A490 Move the ball and reflect it off the walls.
  $A499 Did a wall change the heading? Then play the bounce.
@ $A4A0 label=ball_test_hits
  $A4A0
@ $A4A9 label=ball_set_frame
  $A4A9 Pick the ready-made copy of the normal ball for its place within a character cell. That sprite needs no shift.
  $A4B5 Is the ball still in the playfield?
  $A4BB The ball is lost. Free it from its magnet.
  $A4C3 Mark the ball for removal.
  $A4C7 Take the ball out of the balls in play.
  $A4CE
@ $A4CF label=hit_alien
c $A4CF Kill an alien on contact
D $A4CF Kills the alien when the object touches it. A ball also leaves in a new, partly random direction.
R $A4CF I:IX address of the ball or bat record
  $A4CF Is an alien in play? One that is a blast by now does not count.
  $A4D8 Does the object touch the alien?
@ $A4E0 label=kill_alien
  $A4E0 Turn the alien into a blast.
  $A4F0 The blast is narrower than the alien, so center it, a little lower than the alien's top.
  $A50D Is the killer a ball?
N $A516 The ball turns into one of the two quarters of the circle beside its own, so it flips either its horizontal or its vertical direction. One random byte picks both the quarter and the angle.
  $A516 Does the ball move down to the right or up to the left? Then it can turn down to the left or up to the right.
  $A520 For the other two directions, it can turn down to the right or up to the left.
@ $A523 label=alien_pick_quarter
  $A523 Choose between the two quarters at random.
  $A52A Take the downward one.
@ $A52B label=alien_pick_angle
  $A52B Take a random angle within the quarter. Is it a ball heading?
  $A530 It points along an axis, so keep the angle the ball had.
@ $A535 label=alien_deflect_ball
  $A535 Set the new heading.
  $A539 Restart the count toward a turn.
@ $A541 label=alien_score
  $A541 Queue the sound of the kill.
  $A551 Give 350 points for the alien.
@ $A557 label=fall_speed
g $A557 Vertical speed of a prize, a bomb or a 400-point sign
W $A557,2 Speed, in 256ths of a pixel per pass, negative on the way up
@ $A559 label=fall_fraction
B $A559,1 Fraction of the Y coordinate, in 256ths of a pixel
@ $A55A label=handle_prize_or_bomb
c $A55A Move a prize or a bomb down
D $A55A The object falls faster and faster, up to two pixels per pass. The fall ends when the object meets a bat or leaves the playfield.
R $A55A I:IX address of the record of the prize or bomb
  $A55A Near the bottom of the playfield, test the object against the bats.
  $A562 Set the gain to a 32nd of a pixel per pass in each pass, and the limit to two pixels.
@ $A567 label=fall_object
N $A567 The 400-point sign joins here, with a gain in speed and a speed limit of its own.
  $A567 Raise the speed. Does it reach the limit? The gain is small, so the whole part cannot step over it.
  $A56F Hold the speed at the limit.
@ $A572 label=fall_apply_speed
  $A572 Add the speed to Y, and keep the fraction for the next pass.
  $A584 Is the object still in the playfield?
  $A588 It fell out, so mark it for removal.
  $A58C
@ $A58D label=handle_400_point_sign
c $A58D Move the 400-point sign
D $A58D The sign follows a sideways arc out of the playfield.
R $A58D I:IX address of the sign's record
  $A58D Fetch the place of the sign.
@ $A590 label=sign_drift
  $A590 The operand holds the drift of this sign, in pixels per pass. The side walls stop it.
  $A59B Set the gain to five 32nds of a pixel per pass in each pass. The sign leaves the playfield long before it reaches the limit.
@ $A5A3 label=handle_bullet
c $A5A3 Move a bullet
D $A5A3 Moves the bullet up six pixels per pass until it hits a brick or an alien, or leaves at the top. The gun can fire again as soon as a bullet is gone.
N $A5A3 #UDGTABLE { =h In flight | =h Blast } { #INVERTMASK($7DD2)#UDGARRAY1,71,3,2,mask=2($7DD5-$7DD5-2-16:$7DD4-$7DD4-2-16)(*bullet_1)#POPS#INVERTMASK($7DE4)#UDGARRAY1,71,3,2,mask=2($7DE7-$7DE7-2-16:$7DE6-$7DE6-2-16)(*bullet_2)#POPS#FRAMES(bullet_1,2;bullet_2,2)(spr_bullet_flight) | #INVERTMASK($7DF6)#POKES$7E04,255,2,2;$7E05,0,2,2#UDGARRAY1,71,3,2,mask=2($7DF9-$7DF9-2-16:$7DF8-$7DF8-2-16)(*bullet_blast_1)#POPS#INVERTMASK($7E04)#POKES$7E14,255,1,2;$7E15,0,1,2#UDGARRAY1,71,3,2,mask=2($7E07-$7E07-2-16:$7E06-$7E06-2-16)(*bullet_blast_2)#POPS#INVERTMASK($7E14)#UDGARRAY1,71,3,2,mask=2($7E17-$7E17-2-16:$7E16-$7E16-2-16)(*bullet_blast_3)#POPS#INVERTMASK($7E26)#UDGARRAY1,71,3,2,mask=2($7E29-$7E29-2-16:$7E28-$7E28-2-16)(*bullet_blast_4)#POPS#PUSHS #POKES$6200,255,48,2;$6201,0,48,2#UDGARRAY1,71,3,2,mask=2($6201x1:$6200x1)(*bullet_blast_gone)#POPS#FRAMES(bullet_blast_1,4;bullet_blast_2,4;bullet_blast_3,4;bullet_blast_4,4;bullet_blast_gone,50)(spr_bullet_blast) } TABLE#
R $A5A3 I:IX address of the bullet record
  $A5A3 In Double Play, the points go to the player on whose side the bullet flies.
  $A5AB Count the bullet for the pass.
  $A5B2 Did the bullet hit something? Its blast uses the later frames.
  $A5B9 Swap the two frames of the flight.
  $A5BE Move up. Is the bullet past the top of the screen?
  $A5C8 Is it clear of the top three pixel rows?
  $A5CC No bullet takes this jump. The gun fires from Y 172, and steps of six lead to 4 and then past the top.
@ $A5CE label=bullet_blast
  $A5CE Play the blast, in line with a character column. Does it still run?
@ $A5DE label=bullet_remove
  $A5DE Mark the bullet for removal.
  $A5E2 End the cooldown of the gun. The lowest bit stays, but it makes no difference to the next cooldown.
  $A5EA
@ $A5EB label=bullet_test_hits
  $A5EB Test the bricks. A bullet that hits one can also hit an alien at the same time.
  $A5EE Is an alien in play, and not already in its blast?
  $A5F7 Does the bullet touch the alien?
  $A5FF Turn the alien into a blast, placed as in #R$A4E0(the kill on contact).
  $A62C Turn the bullet into its own blast, in line with a character column.
  $A644 Queue the sound of the kill.
  $A654 Give 350 points for the alien.
@ $A65A label=smash_timer
g $A65A Smash time used
B $A65A,1 0–248, one count per ball in every second pass
@ $A65B label=queue_catch_sound
c $A65B Queue the sound of a caught prize
  $A65B Put the sound in the slot that the search returns.
  $A66A
@ $A66B label=other_gun_state
g $A66B Gun state of the other bat
B $A66B,1 Gun state, as in #R$A85F
@ $A66C label=swap_gun_state
c $A66C Swap the gun states of the two bats
D $A66C Lets one routine serve both bats in Double Play.
  $A66C Exchange the two states.
  $A67A
@ $A67B label=test_prize_or_bomb
c $A67B Test a prize or a bomb against the bats
D $A67B Gives a #LINK(Prizes#prizes)(prize) to the bat that catches it. Every prize except Rocket also ends the one that the bat held.
N $A67B A bomb that hits a bat gives no points and takes every ball out of play.
R $A67B I:A Y coordinate of the prize or bomb
R $A67B I:IX address of the record of the prize or bomb
  $A67B Is the prize or bomb too low to count?
  $A67E Does it meet bat 1? Two pixels at the right and at the bottom of each contact area do not count.
  $A687 Only Double Play has another bat to test.
  $A68D Does it meet bat 2? Here those pixels count, so bat 2 reaches a little farther.
  $A695 Go on with bat 2, with its own gun state in place.
@ $A69E label=meet_bat
  $A69E Is it a bomb?
  $A6A5 The bomb ends play: no ball counts any more.
  $A6A8
@ $A6A9 label=prize_points
  $A6A9 Set the #R$9653(scorer) by the side of the bat.
  $A6B1 The Smash time starts again, even if the other bat holds Smash.
  $A6B5 Give 400 points for the prize.
  $A6BB An Extra life prize has a sound of its own.
  $A6C3 The bat gives up the prize it held. Was it the Gun?
  $A6C8 Let the gun close.
@ $A6CD label=prize_to_sign
  $A6CD The pass counter gives the 400-point sign a start speed of one or two pixels up per pass.
@ $A6D5 ssub=LD (fall_speed+1),A
  $A6DC Give the sign a random sideways drift of one or two pixels per pass. Does it go right?
  $A6E7 It goes left.
@ $A6E9 label=sign_start
@ $A6E9 ssub=LD (sign_drift+1),A
  $A6E9 Start the sign in the prize's place, so no new prize falls until it is gone.
  $A6F7 Is it the Rocket?
  $A6FF The bat holds the new prize. Is it the Gun?
  $A709 Let the gun open.
@ $A70E label=prize_test_size
  $A70E Is it the Size prize?
  $A712 Every other prize takes the extra width away. Is the bat wide?
  $A71A Start to shrink the bat.
  $A726 Queue the sound of a bat that shrinks.
  $A735 Let the shrinkage begin on an odd pass.
@ $A73D label=prize_test_5000
  $A73D Is it the 5000 points prize?
@ $A742 keep
  $A742 Add the points on top of the 400.
@ $A748 label=prize_test_aliens
  $A748 Is it Kill Aliens?
  $A74C Is an alien in play, and not already in its blast?
  $A755 Kill the alien. The test for Kill Aliens stands in for the object that hit it, because its first byte does not read as a ball.
@ $A757 ssub=LD IX,prize_test_aliens
  $A764
@ $A765 label=prize_test_life
  $A765 Is it an Extra life?
  $A76A Is it Slow?
  $A76E The bat does not keep this prize.
  $A772 Every ball drops below the speed of a serve.
  $A77D Start the count to each ball's next speed increase at a random value.
  $A799
@ $A79A label=prize_test_triple
  $A79A Is it Triple ball?
  $A79D Three balls are in play.
  $A7A2 The bat does not keep this prize.
@ $A7A6 label=split_source
  $A7A6 Take the place of the only ball in play.
  $A7B0 Does the ball use the first of the three ball headings in its quarter of the circle? The new balls get the other two.
  $A7BC Does it use the second one?
  $A7C3 Any other heading counts as the third one.
@ $A7C6 label=split_quarter
  $A7C6 Move the two free headings into the quarter of the ball.
@ $A7CC ssub=LD (split_heading_1+3),A
@ $A7D5 ssub=LD (split_heading_2+3),A
  $A7D8 Take the ball's speed, kind and frame.
  $A7E1 Is ball 1 out of play?
  $A7EB Ball 1 is the source, so ball 2 joins.
@ $A7EF label=split_ball_1
  $A7EF Start the new ball at the place of the source, with the first free heading.
@ $A806 label=split_heading_1
  $A80A Is ball 2 out of play?
  $A814 Ball 2 is taken, so ball 3 joins.
@ $A818 label=split_ball_2
  $A818 Start the new ball at the place of the source, with the second free heading.
@ $A82F label=split_heading_2
  $A833
@ $A834 label=prize_size
  $A834 Size: let the bat grow. Does a gun have to close first?
  $A842 Until it does, take the frame of the gun bat.
@ $A844 label=prize_size_frame
  $A844 Set the sprite.
  $A847 Queue the sound of growth.
  $A856 Let the change begin on an odd pass.
  $A85E
@ $A85F label=gun_state
g $A85F Gun state of the bat
B $A85F,1 0 for no change, 1 to open, 65 while the gun opens, 128 to close, 192 while it closes
@ $A860 label=gain_life
c $A860 Give the player an extra life
D $A860 The extra life appears in the row of lives.
  $A860 Draw one more sprite in the row of lives.
  $A86F Is there room for another one in the row?
  $A87C Step to the next place.
@ $A87F label=life_sound
  $A87F Queue the sound of an extra life.
  $A88C Rule out another Extra life prize in this life.
  $A891 Add the life.
  $A898
@ $A899 label=extra_life_used
g $A899 Extra life prize used
B $A899,1 1 if a bat caught an Extra life prize in this life, else 0
@ $A89A label=handle_rocket
c $A89A Lift the bat with the rocket
D $A89A Lifts the rocket and the bat slowly for 56 passes. It then speeds them up until they leave at the top of the playfield.
N $A89A #UDGTABLE { #PUSHS #POKES$891D,27#INVERTMASK($891C)#POKES$89C0,255,3,2;$89C1,0,3,2#UDGARRAY3,71,3,6,mask=2($891F-$89B3-2-48:$891E-$89B2-2-48){height=84}(*rocket_1)#POPS#POPS#INVERTMASK($89C0)#UDGARRAY3,71,3,6,mask=2($89C3-$8A57-2-48:$89C2-$8A56-2-48){height=84}(*rocket_2)#POPS#FRAMES(rocket_1,2;rocket_2,2)(spr_rocket_flight) } TABLE#
R $A89A I:IX address of the rocket record
  $A89A Alternate the two frames of the rocket.
  $A8A5 Add an eighth of a pixel per pass to the upward speed. Is the slow start over?
@ $A8A8 keep
  $A8B3 Keep the higher speed. The slow start skips this instruction, so each of its passes starts from the same speed.
@ $A8B6 label=rocket_rise
  $A8B6 Move the rocket and keep the fraction for the next pass.
  $A8C6 Carry the bat along, just above the rocket. The launch takes the other bat out of play, so its new place never shows.
  $A8CE
@ $A8CF label=rocket_speed
g $A8CF Vertical speed of the rocket
W $A8CF,2 Speed, in 256ths of a pixel per pass, negative on the way up
@ $A8D1 label=rocket_fraction
B $A8D1,1 Fraction of the Y coordinate, in 256ths of a pixel
@ $A8D2 label=handle_spark
c $A8D2 Move a spark
D $A8D2 Bounces the spark off the walls and shrinks it at shorter and shorter intervals. The spark ends when it goes out or falls out of the playfield.
N $A8D2 #UDGTABLE { #INVERTMASK($8342)#UDGARRAY2,71,3,4,mask=2($8345-$8367-2-32:$8344-$8366-2-32){height=33}(*spark_1)#POPS#INVERTMASK($8370)#POKES$8386,255,1,2;$8387,0,1,2#POKES$6200,255,48,2;$6201,0,48,2#UDGARRAY2,71,3,2,mask=2($8373:$8372;$6201:$6200;$8383:$8382;$6201:$6200){height=33}(*spark_2)#POPS#INVERTMASK($8386)#POKES$8398,255,3,2;$8399,0,3,2#POKES$6200,255,48,2;$6201,0,48,2#UDGARRAY2,71,3,2,mask=2($8389:$8388;$6201:$6200;$8399:$8398;$6201:$6200){height=33}(*spark_3)#POPS#INVERTMASK($8398)#POKES$83A6,255,5,2;$83A7,0,5,2#POKES$6200,255,48,2;$6201,0,48,2#UDGARRAY2,71,3,2,mask=2($839B:$839A;$6201:$6200;$83AB:$83AA;$6201:$6200){height=33}(*spark_4)#POPS#INVERTMASK($83A6)#POKES$83B0,255,7,2;$83B1,0,7,2#POKES$6200,255,48,2;$6201,0,48,2#UDGARRAY2,71,3,2,mask=2($83A9:$83A8;$6201:$6200;$83B9:$83B8;$6201:$6200){height=33}(*spark_5)#POPS#PUSHS #POKES$6200,255,48,2;$6201,0,48,2#UDGARRAY2,71,3,2,mask=2($6201x4:$6200x4){height=33}(*spark_gone)#POPS#FRAMES(spark_1,70;spark_2,28;spark_3,13;spark_4,7;spark_5,3;spark_gone,50)(spr_spark) } TABLE#
R $A8D2 I:IX address of the spark record
  $A8D2 Move the spark. Did it fall out of the playfield?
  $A8DC Bounce off the walls. Does the present frame go on?
  $A8E3 Was this the last frame?
  $A8EA Take the next, smaller frame.
  $A8F0 Halve the base duration. The new frame lasts one pass longer than that.
  $A8FC
@ $A8FD label=spark_remove
  $A8FD Mark the spark for removal.
  $A901
@ $A902 label=handle_ufo
c $A902 Move a UFO
D $A902 The UFO drops bombs on its random flight. It can leave the playfield through the bottom.
N $A902 #UDGTABLE { #INVERTMASK($83B0)#POKES$8406,255,15,2;$8407,0,15,2#UDGARRAY3,71,3,6,mask=2($83B3-$8417-2-48:$83B2-$8416-2-48){height=57}(*ufo_1)#POPS#INVERTMASK($8406)#POKES$8462,255,12,2;$8463,0,12,2#UDGARRAY3,71,3,6,mask=2($8409-$846D-2-48:$8408-$846C-2-48){height=57}(*ufo_2)#POPS#INVERTMASK($8462)#POKES$84C4,255,9,2;$84C5,0,9,2#UDGARRAY3,71,3,6,mask=2($8465-$84C9-2-48:$8464-$84C8-2-48){height=57}(*ufo_3)#POPS#INVERTMASK($84C4)#POKES$852C,255,6,2;$852D,0,6,2#UDGARRAY3,71,3,6,mask=2($84C7-$852B-2-48:$84C6-$852A-2-48){height=57}(*ufo_4)#POPS#INVERTMASK($852C)#POKES$859A,255,3,2;$859B,0,3,2#UDGARRAY3,71,3,6,mask=2($852F-$8593-2-48:$852E-$8592-2-48){height=57}(*ufo_5)#POPS#INVERTMASK($859A)#UDGARRAY3,71,3,6,mask=2($859D-$8601-2-48:$859C-$8600-2-48){height=57}(*ufo_6)#POPS#FRAMES(ufo_1,6;ufo_2,6;ufo_3,6;ufo_4,6;ufo_5,6;ufo_6,6;ufo_5,6;ufo_4,6;ufo_3,6;ufo_2,6)(spr_ufo_flight) } TABLE#
R $A902 I:IX address of the alien record
  $A902 Is the UFO past the top border?
  $A909 It comes in from behind the border, one pixel per pass.
  $A90C
@ $A90D label=ufo_fly
N $A90D A UFO that touches a brick glides clear of it, one pixel per pass, and then flies on.
  $A90D Let it drop a bomb. Does it glide?
  $A917 Go on with the glide, which tests no walls and no bricks.
@ $A91C label=ufo_free_flight
  $A91C Every fourth pass, turn one step or pick a new target heading.
  $A926 Fly on along the heading.
  $A929 Start a glide if the UFO touches a brick.
  $A92C Keep the UFO inside the walls.
@ $A92F label=ufo_test_bottom
  $A92F Is it still in the playfield?
  $A936 It flew out, so mark it for removal.
  $A93A
@ $A93B label=ufo_animate
  $A93B Animate the UFO. The mask is empty, so the pass counter never skips a pass.
  $A943 Did the last brick test find a hit? Then choose a new target heading. In a glide, that test belongs to a ball or a bullet, or to an earlier pass.
  $A94A
@ $A94B label=unused_alien_frame
c $A94B Set the frames of an alien by its heading
D $A94B No jump to this code was found.
  $A94B One bit of a value picks a half of the list.
  $A94E Does the alien head to the left?
  $A959 Take the entry for a rightward heading.
@ $A95B label=unused_frame_look_up
  $A95B Set the frame and the frame limits from the entry.
  $A96A Each frame lasts four passes.
  $A96E
@ $A96F label=unused_alien_frames
b $A96F Alien frames by heading
D $A96F Two bytes per entry: a frame, then the last frame in the high digit and the restart frame in the low digit. Straight down counts as left and straight up as right.
B $A96F,2,2 Leftward heading, first half
B $A971,2,2 Rightward heading, first half
B $A973,2,2 Leftward heading, second half
B $A975,2,2 Rightward heading, second half
@ $A977 label=drop_bomb
c $A977 Drop a bomb from an alien
D $A977 Lets a bomb go at random. A prize, a bomb and a 400-point sign share one slot, so a bomb never falls together with either of the others.
R $A977 I:IX address of the alien record
  $A977 Is the slot in use?
  $A97C Add the two random bytes. Only one value in 64 lets a bomb go.
  $A987 The bomb has no old sprite to erase.
  $A98A The bomb starts eight pixels below the top of the alien. Is that place below the playfield?
  $A992 Set its Y coordinate and its kind. A bomb moves as a prize does.
  $A99A Start it eight pixels in from the left edge of the alien.
  $A9A2 Give it the bomb's frame.
  $A9A7 Set the contact size and the sprite size.
  $A9B5 The fall starts from rest.
  $A9BB
@ $A9BC label=handle_bird
c $A9BC Move a bird
D $A9BC A bird flies as #R$A902(a UFO) does.
N $A9BC #UDGTABLE { #INVERTMASK($860E)#POKES$866A,255,6,2;$866B,0,6,2#UDGARRAY3,71,3,6,mask=2($8611-$8675-2-48:$8610-$8674-2-48){height=51}(*bird_1)#POPS#INVERTMASK($866A)#POKES$86C6,255,6,2;$86C7,0,6,2#UDGARRAY3,71,3,6,mask=2($866D-$86D1-2-48:$866C-$86D0-2-48){height=51}(*bird_2)#POPS#INVERTMASK($86C6)#POKES$8722,255,6,2;$8723,0,6,2#UDGARRAY3,71,3,6,mask=2($86C9-$872D-2-48:$86C8-$872C-2-48){height=51}(*bird_3)#POPS#INVERTMASK($8722)#POKES$877B,$30#POKES$877E,255,6,2;$877F,0,6,2#UDGARRAY3,71,3,6,mask=2($8725-$8789-2-48:$8724-$8788-2-48){height=51}(*bird_4)#POPS#INVERTMASK($8778)#POKES$877B,$30#UDGARRAY3,71,3,6,mask=2($877B-$87DF-2-48:$877A-$87DE-2-48){height=51}(*bird_5)#POPS#FRAMES(bird_1,8;bird_2,8;bird_3,8;bird_4,8;bird_3,8;bird_2,8;bird_1,8;bird_5,8)(spr_bird_flight) } TABLE#
R $A9BC I:IX address of the alien record
  $A9BC Is the bird past the top border?
  $A9C3 It still comes in from behind the border.
  $A9C6
@ $A9C7 label=bird_fly
  $A9C7 Let it drop a bomb.
  $A9CA Keep the heading before the turn, measured from straight down.
@ $A9D1 ssub=LD (bird_old_heading+1),A
  $A9D4 Does the bird glide?
  $A9DB Go on with the glide.
@ $A9E0 label=bird_free_flight
  $A9E0 Every fourth pass, turn one step or pick a new target heading.
  $A9EA Fly on along the heading.
  $A9ED Start a glide if the bird touches a brick.
  $A9F0 Keep the bird inside the walls.
@ $A9F3 label=bird_test_bottom
  $A9F3 Is it still in the playfield?
  $A9FA It flew out, so mark it for removal.
  $A9FE
@ $A9FF label=bird_animate
  $A9FF Go on with the animation.
@ $AA02 label=bird_old_heading
N $AA02 This part works out another frame number, 14 − frame, when the bird turns from left to right or back. Nothing stores the result, so the bird keeps the frame it has.
  $AA02 Does the bird still head to the same side as before?
  $AA10 Write the frame limits back as they are. Did the bird head to the left before?
  $AA1A Mirror the frame number with a subtraction.
@ $AA21 label=bird_mirror_from_left
  $AA21 Mirror the frame number with a bit flip, which works for the eight frames of the bird.
@ $AA28 label=bird_test_hit
  $AA28 Did the last brick test find a hit? Then choose a new target heading.
  $AA2F
@ $AA30 label=handle_alien_blast
c $AA30 Animate an alien blast
D $AA30 The blast stays in one place for one run of its animation.
N $AA30 #UDGTABLE { #INVERTMASK($87E6)#POKES$881C,255,12,2;$881D,0,12,2#UDGARRAY2,71,3,4,mask=2($87E9-$882B-2-32:$87E8-$882A-2-32){height=57}(*alien_blast_1)#POPS#INVERTMASK($881C)#POKES$8852,255,12,2;$8853,0,12,2#UDGARRAY2,71,3,4,mask=2($881F-$8861-2-32:$881E-$8860-2-32){height=57}(*alien_blast_2)#POPS#INVERTMASK($8852)#POKES$888C,255,10,2;$888D,0,10,2#UDGARRAY2,71,3,4,mask=2($8855-$8897-2-32:$8854-$8896-2-32){height=57}(*alien_blast_3)#POPS#INVERTMASK($888C)#POKES$88CE,255,6,2;$88CF,0,6,2#UDGARRAY2,71,3,4,mask=2($888F-$88D1-2-32:$888E-$88D0-2-32){height=57}(*alien_blast_4)#POPS#INVERTMASK($88CE)#UDGARRAY2,71,3,4,mask=2($88D1-$8913-2-32:$88D0-$8912-2-32){height=57}(*alien_blast_5)#POPS#PUSHS #POKES$6200,255,48,2;$6201,0,48,2#UDGARRAY2,71,3,2,mask=2($6201x6:$6200x6){height=57}(*alien_blast_gone)#POPS#FRAMES(alien_blast_1,2;alien_blast_2,4;alien_blast_3,4;alien_blast_4,4;alien_blast_5,4;alien_blast_4,4;alien_blast_3,4;alien_blast_2,4;alien_blast_1,4;alien_blast_gone,50)(spr_alien_blast) } TABLE#
R $AA30 I:IX address of the alien record
  $AA30 Go on with the animation. Is it short of the last frame?
  $AA3F Mark the blast for removal. The last frame never shows.
  $AA43
@ $AA44 label=glide_alien
c $AA44 Move an alien toward its glide target
D $AA44 Moves the alien one pixel closer along each axis, and ends the glide at the target.
R $AA44 I:IX address of the alien record
R $AA44 I:HL glide target, X coordinate in L and Y coordinate in H
  $AA44 Is the target clear of the left wall by a character column?
  $AA49 Move the target to the right.
@ $AA4E label=glide_step_x
  $AA4E Is the alien already at the X of the target?
  $AA54 Is it left of the target?
  $AA56 Take two steps to the left. The step to the right that follows takes one of them back.
@ $AA5C label=glide_right
  $AA5C Take one step to the right.
@ $AA5F label=glide_step_y
  $AA5F Is the alien at the height of the target?
  $AA65 Is it above the target?
  $AA67 Take one step up.
  $AA6A
@ $AA6B label=glide_down
  $AA6B Take one step down.
  $AA6E
@ $AA6F label=glide_test_end
  $AA6F Is the X of the target still ahead?
  $AA74 The glide is over.
  $AA7A
@ $AA7B label=alien_glide_x
g $AA7B Glide target of the alien
B $AA7B,1 X coordinate in pixels
@ $AA7C label=alien_glide_y
B $AA7C,1 Y coordinate in pixels, or 0 for no target
@ $AA7D label=steer_alien
c $AA7D Turn an alien toward its target heading
D $AA7D Turns the alien toward its target heading. Once it faces that heading, it takes a new random target.
R $AA7D I:IX address of the alien record
R $AA7D I:B turn per call, in 64ths of a circle
  $AA7D Does the alien face its target heading?
  $AA86 Take the shorter way round. Is the target clockwise from here?
  $AA8B Turn counterclockwise.
@ $AA8D label=steer_apply
  $AA8D Set the new heading.
  $AA93
@ $AA94 label=pick_alien_heading
  $AA94 Pick any of the 64 headings at random as the next target.
  $AA9C
@ $AA9D label=launch_rocket
c $AA9D Put the rocket under the bat
D $AA9D Starts the flight of the bat that caught the Rocket prize. The flight ends the round.
R $AA9D I:IY address of the bat record
  $AA9D Put the rocket in play, with nothing of it on the screen yet.
@ $AAA6 ssub=LD (rocket_bat+1),IY
  $AAA6 Note which bat the rocket carries.
  $AAAA Take the offset that suits a normal bat.
  $AAB3 Take the offset that suits a wide bat.
@ $AAB5 label=rocket_place
  $AAB5 Put the rocket under the bat.
  $AAC3 Show the rocket at its full height.
  $AAC8 Start the flight from rest.
  $AACE Give the bat back the prize it held. If that was the Gun, the gun does not close, because a bat runs no gun change during the flight.
  $AAD1
@ $AAD2 label=animate_object
c $AAD2 Advance the animation of an object
R $AAD2 I:IX address of the object record
  $AAD2 Count down the delay. Does the present frame go on?
  $AADA The delay is over. Is the next frame past the last one?
  $AAEE Go back to the restart frame.
@ $AAF2 label=animate_set_frame
  $AAF2 Set the frame and its sprite size. The delay starts again from its reload value, so a frame lasts one call more than that value.
@ $AB02 label=animate_store_delay
  $AB02 Keep the delay for the next call.
  $AB05
@ $AB06 label=set_sprite_size
c $AB06 Copy the sprite size into an object
D $AB06 Copies the first two bytes of the object's sprite, its width in bytes and its height in pixel rows.
R $AB06 I:IX address of the object record
  $AB06 Find the sprite of the present frame and take its size.
  $AB12
@ $AB13 label=queue_bounce_sound
c $AB13 Queue the sound of a bounce
  $AB13 Put the sound in the slot that the search returns.
  $AB1E
@ $AB1F label=bounce_off_bat
c $AB1F Bounce a ball off a bat
D $AB1F The part of the bat that the ball hits decides its new heading. A normal bat with the Hand prize holds the ball.
R $AB1F I:IX address of the ball record
  $AB1F Is the ball still far above the bats?
  $AB25 Did the last draw show the ball deep beside the bats? Then no bat can save it.
  $AB2B Does the ball touch bat 1?
  $AB34 Outside Double Play, no other bat can save the ball.
  $AB3A Does the ball touch bat 2?
@ $AB42 label=bat_claim_ball
N $AB42 The last bat to hit a ball claims it for the side of the playfield that the bat is on.
  $AB42 Give the ball to the left side. Is the bat in the right half?
  $AB4C Give it to the right side.
@ $AB50 label=bat_test_hand
  $AB50 Queue the bounce sound. Does the bat have the Hand prize?
  $AB5A Only a bat of normal width can hold a ball.
  $AB61 Measure how far the ball is from the left end of the bat. Does it hang over that end?
  $AB69 Take the left end as its place.
@ $AB6A label=bat_round_place
  $AB6A Round the distance down to a multiple of four. Is it within the bat?
  $AB70 A ball that only touches the right end gets the last place.
@ $AB72 label=bat_hold_ball
  $AB72 Hold the ball at that place on top of the bat, for 176 passes at most.
  $AB84
@ $AB85 label=bat_reflect_ball
  $AB85 Lift the ball clear of the bat.
  $AB89 Restart the count toward a turn. The side stays.
  $AB91 Is the bat of normal width?
  $AB9B Any other width uses the zones of the wide bat, also during a resize.
@ $AB9E label=bat_find_zone
  $AB9E Measure from the left end of the bat to the middle of the ball. A ball past that end is in the zone at the end.
@ $ABA8 label=bat_zone_loop
  $ABA8 Does the ball fall within this zone?
  $ABAB Try the next zone to the right.
@ $ABAF label=bat_use_zone
  $ABAF Is the zone in the left half of the bat?
  $ABB5 The middle and the right half use the headings as they stand.
@ $ABB8 label=bat_left_half
  $ABB8 The left half uses the headings of the right half, so mirror the ball's heading before and after the bounce.
@ $ABBF label=bat_mirror_heading
  $ABBF Swap left and right in the heading.
  $ABCA
@ $ABCB label=bat_look_up_heading
N $ABCB The headings of a ball are the multiples of four that lie on no axis, three to a quarter of the circle. The two downward quarters give the six columns of the list.
  $ABCB Go to the row of the zone, six headings per row.
  $ABD7 Start with the flattest heading down to the right.
@ $ABD9 label=bat_heading_loop
  $ABD9 Does this column belong to the heading of the ball?
  $ABDE Go to the next column. Is its heading straight down?
  $ABE5 No column exists for that one, so skip it.
@ $ABE9 label=bat_set_heading
  $ABE9 Take the new heading from the list.
  $ABED
@ $ABEE label=normal_bat_zones
b $ABEE Bounce zones of a bat
D $ABEE Two lists of seven zones, first for the normal bat and then for the wide one. A zone is two bytes.
D $ABEE #TABLE(default,,:w) { =h Offset | =h Content } { 0 | Right edge of the zone in pixels from the left end of the bat, not included in the zone, or 255 for the last zone } { 1, bits 0–1 | Row of #R$AC0A(the headings) } { 1, bit 2 | Set for the left half } TABLE#
B $ABEE,2,2 End of the bat, left half
B $ABF0,2,2 Outer part, left half
B $ABF2,2,2 Inner part, left half
B $ABF4,2,2 Middle
B $ABF6,2,2 Inner part, right half
B $ABF8,2,2 Outer part, right half
B $ABFA,2,2 End of the bat, right half
@ $ABFC label=wide_bat_zones
B $ABFC,2,2 End of the bat, left half
B $ABFE,2,2 Outer part, left half
B $AC00,2,2 Inner part, left half
B $AC02,2,2 Middle
B $AC04,2,2 Inner part, right half
B $AC06,2,2 Outer part, right half
B $AC08,2,2 End of the bat, right half
@ $AC0A label=bounce_headings
b $AC0A Ball headings after a bat bounce
D $AC0A Four rows of six headings in 64ths of a circle, clockwise from the right. A row belongs to a part of the bat, for the right half. A column belongs to the heading before the bounce, clockwise from the flattest one to the right.
B $AC0A,6,6 Middle, a plain reflection
B $AC10,6,6 Inner part
B $AC16,6,6 Outer part
B $AC1C,6,6 End of the bat
@ $AC22 label=test_overlap
c $AC22 Test two objects for overlap
D $AC22 Compares the contact areas of the two objects. A shared edge counts only when the object in #REGiy lies to the left or above.
R $AC22 I:IX address of one object record
R $AC22 I:IY address of the other object record
R $AC22 O:F carry set if the objects overlap
  $AC22 Do they overlap from left to right?
  $AC32 Go on with the overlap from top to bottom.
@ $AC3E label=overlap_on_axis
N $AC3E The test compares the distance between the two starts with the size of the span that starts first.
  $AC3E Does the other object start first?
  $AC41 No: compare the distance with the size of the one object.
  $AC42
@ $AC43 label=overlap_other_first
  $AC43 Yes: add the size of the other to the negative distance. The sum also carries when the two are equal.
  $AC44
@ $AC45 label=test_deep_overlap
c $AC45 Test two objects for an overlap past their edges
D $AC45 Takes two pixels off the right and bottom edges of each contact area. A shared edge counts as in the #R$AC22(plain overlap test).
R $AC45 I:IX address of one object record
R $AC45 I:IY address of the other object record
R $AC45 O:F carry set if the objects overlap
  $AC45 Do they overlap from left to right?
  $AC55 Go on with the overlap from top to bottom.
@ $AC61 label=deep_overlap_on_axis
  $AC61 Does the other object start first?
  $AC64 No: compare the distance with the reduced size of the one object.
  $AC67
@ $AC68 label=deep_other_first
  $AC68 Yes: compare it with the reduced size of the other.
  $AC6B
@ $AC6C label=keep_in_playfield
c $AC6C Keep an object inside the playfield
D $AC6C Stops the object at the top, left and right walls. The bottom is open.
R $AC6C I:IX address of the object record
  $AC6C Test the three walls in turn.
@ $AC75 label=bounce_off_walls
c $AC75 Bounce an object off the walls
D $AC75 Reflects the heading at the top, left and right walls. In a corner the object bounces off both walls.
R $AC75 I:IX address of the object record
  $AC75 Swap up and down at the top wall.
  $AC7D Swap left and right at the left wall.
  $AC85 Is the object clear of the right wall?
  $AC89 Swap left and right there too.
@ $AC8C label=unused_clamp_to_bottom
c $AC8C Keep an object above a line near the bottom of the playfield
D $AC8C No jump to this code was found.
  $AC8C Is the object above the line?
  $AC92 Put it back on the line.
  $AC96
@ $AC97 label=clamp_to_top
c $AC97 Keep an object below the top wall
R $AC97 I:IX address of the object record
R $AC97 O:F carry set if the object was past the wall
  $AC97 Is the object below the wall?
  $AC9D Put it against the wall.
  $ACA1
@ $ACA2 label=clamp_to_left
c $ACA2 Keep an object right of the left wall
R $ACA2 I:IX address of the object record
R $ACA2 O:F carry set if the object was past the wall
  $ACA2 Is the object clear of the wall?
  $ACA8 Put it against the wall.
  $ACAC
@ $ACAD label=clamp_to_right_half
c $ACAD Keep a bat in the right half
D $ACAD Stops the bat at the middle of the playfield in Double Play.
R $ACAD I:IX address of the bat record
  $ACAD Is the bat in its half?
  $ACB3 Put the bat against the middle.
  $ACB7 A complete bat at the middle is on a character boundary, so take the frame that is not shifted.
  $ACBB
@ $ACBC label=clamp_to_right
c $ACBC Keep an object left of the right wall
R $ACBC I:IX address of the object record
R $ACBC O:F carry clear if the object was past the wall
  $ACBC Is the right edge of the object clear of the wall?
  $ACC5 Put the right edge against the wall.
  $ACCD
@ $ACCE label=clamp_to_left_half
c $ACCE Keep a bat in the left half
D $ACCE Stops the bat at the middle of the playfield in Double Play.
R $ACCE I:IX address of the bat record
  $ACCE Is the right edge of the bat short of the middle?
  $ACD7 Put the right edge against the middle.
  $ACDF Is the bat of normal width?
  $ACE6 Is it wide?
@ $ACE9 label=left_half_shift
  $ACE9 A complete bat of either width is half a character off a boundary here, so take the shifted frame.
  $ACED
@ $ACEE label=reflect_heading
c $ACEE Reflect the heading of an object
N $ACEE Left and right swap in 32 − heading, and up and down swap in 64 − heading. The complement of the low bits plus one gives both, modulo the full circle.
R $ACEE I:IX address of the object record
R $ACEE I:B 31 to swap left and right, 63 to swap up and down
  $ACEE Reflect the heading.
  $ACF8
@ $ACF9 label=scale_by_speed
c $ACF9 Multiply a step by the speed of an object
N $ACF9 Each set bit of the speed, from the lowest, adds the step to the sum. The step doubles from one bit to the next.
R $ACF9 I:C step at speed 1, in 256ths of a pixel
R $ACF9 I:IX address of the object record
R $ACF9 O:HL step at the object's speed, in 256ths of a pixel
  $ACF9 Start from a sum of zero.
@ $AD04 label=scale_next_bit
  $AD04 Are all bits of the speed done?
  $AD06 Double the step for the next bit.
@ $AD0A label=scale_test_bit
  $AD0A Is the next bit of the speed clear?
  $AD0E Add the step, which leaves the zero flag alone. Does the speed have bits left?
  $AD12
@ $AD13 label=scale_step
c $AD13 Scale a signed step by the speed of an object
R $AD13 I:BC size of the step at speed 1 in C, with 255 in B for a negative step
R $AD13 I:IX address of the object record
R $AD13 O:HL signed step, in 256ths of a pixel
  $AD13 Scale the size of the step. Is the step positive?
  $AD1A Make the result negative.
  $AD21
@ $AD22 label=get_heading_step
c $AD22 Turn a heading into a step
D $AD22 Gives the step for speed 1, just under a pixel long.
N $AD22 X grows to the right and Y grows downward. Each quarter includes the axis that it starts from. The angle a runs from that axis. The list gives cos a when read forward and sin a when read backward.
N $AD22 #TABLE(default) { =h Quarter | =h Horizontal step | =h Vertical step } { Down to the right | cos a | sin a } { Down to the left | −sin a | cos a } { Up to the left | −cos a | −sin a } { Up to the right | sin a | −cos a } TABLE#
R $AD22 I:IX address of the object record
R $AD22 O:BC size of the horizontal step in C, with 255 in B for a negative step
R $AD22 O:HL size of the vertical step in L, with 255 in H for a negative step
  $AD22 Take cos a.
  $AD2F Take sin a from the mirrored place in the list.
  $AD3A Is the heading in the first quarter? Then both steps stand as they are.
  $AD43 Is it in the second quarter?
  $AD47 Swap the two steps.
  $AD4A Make the horizontal step negative.
  $AD4B
@ $AD4C label=step_up_left
  $AD4C Is it in the third quarter?
  $AD50 Make both steps negative.
  $AD52
@ $AD53 label=step_up_right
  $AD53 The fourth quarter swaps the two steps.
  $AD56 Make the vertical step negative.
  $AD57
@ $AD58 label=heading_steps
b $AD58 Steps of a quarter circle
D $AD58 The cosine of each heading from the start of a quarter circle to its end, one byte each, in 256ths of a pixel. A full step is 255.
B $AD58,16,8 Headings from the start of the quarter
B $AD68,1 End of the quarter, at a right angle
@ $AD69 label=move_object
c $AD69 Move an object along its heading
D $AD69 Moves the object by one pass. Its speed is close to the number of pixels it covers.
R $AD69 I:IX address of the object record
  $AD69 Add the horizontal step to X.
  $AD7D Add the vertical step to Y.
  $AD8E
@ $AD8F label=draw_shimmer_frame
c $AD8F Draw one frame of the shimmer before a serve
D $AD8F Draws it on every unbreakable brick and every metal brick with no hit, on the screen alone. The screen buffer keeps the plain bricks.
R $AD8F I:IX address of the frame's pointer
@ $AD93 ssub=LD HL,SCREEN_BASE+$81
  $AD8F Start with the first brick of the top row.
@ $AD98 label=shimmer_row
  $AD98 Draw the frame on one row of bricks.
  $AD9D Go down one character row, the height of a brick.
  $ADA4 The next row of bricks lies in the next third of the screen.
@ $ADA8 label=shimmer_row_next
  $ADA8 Repeat for every row of bricks.
  $ADAB
@ $ADAC label=draw_shimmer_row
c $ADAC Draw a shimmer frame on one row of bricks
R $ADAC I:IX address of the frame's pointer
R $ADAC I:IY address of the first brick of the row
R $ADAC I:HL screen address of the first brick
R $ADAC O:IY address of the first brick of the next row
  $ADAC Set the count of places in a row.
@ $ADAE label=shimmer_brick
  $ADAE Draw the frame on one brick.
  $ADB3 A brick is two character columns wide.
  $ADB6 Repeat for the rest of the row.
  $ADBB
@ $ADBC label=draw_shimmer
c $ADBC Draw a shimmer frame on an unbreakable or unhit metal brick
D $ADBC Leaves out a gap, a normal brick and a metal brick that took its first hit.
R $ADBC I:IX address of the frame's pointer
R $ADBC I:IY address of the brick
R $ADBC I:HL screen address of the brick
  $ADBC Leave if the place holds no brick.
  $ADC1 Leave if the next hit breaks the brick.
  $ADC6 Find the frame.
@ $ADCC ssub=LD (draw_shimmer_sp+1),SP
  $ADCC The stack pointer reads the frame, two bytes at a time, so keep its value for the end.
@ $ADD5 label=shimmer_pixel_row
  $ADD5 Draw one pixel row of the frame and go down to the next.
@ $ADDD label=draw_shimmer_sp
  $ADDD The operand holds the stack pointer of the caller.
  $ADE0
@ $ADE1 label=draw_bricks
c $ADE1 Draw the bricks of the round in the screen buffer
D $ADE1 Draws every brick with its color and its shadow on the playfield.
@ $ADE5 ssub=LD HL,screen_buffer+$0401
  $ADE1 Start with the first brick of the top row.
@ $ADEB ssub=LD HL,attr_buffer+$A2
  $ADEB The attributes start below the right half of that brick, where its shadow falls.
  $ADF1 Set the count of rows.
@ $ADF3 label=place_row
  $ADF3 Draw the row of bricks.
  $ADFB Draw its shadow before the next row of bricks covers it.
  $ADFE Move the pixel position down by the height of a brick.
  $AE05 Move the attribute position down one character row.
  $AE0F Repeat for every row of bricks.
  $AE12
@ $AE13 label=draw_brick_row
c $AE13 Draw one row of bricks in the screen buffer
R $AE13 I:IY address of the first brick of the row
  $AE13 Start at the first place of the row.
@ $AE18 label=place_brick
  $AE18 Draw the brick unless there is a gap in its place.
  $AE21 A brick is two character columns wide.
  $AE24 Repeat for the rest of the row.
  $AE29
@ $AE2A label=shade_brick_row
c $AE2A Shade the playfield under one row of bricks
D $AE2A Dims the cell below the right half of each brick and the playfield cell to the right of that.
R $AE2A I:IY address of the first brick of the row
R $AE2A O:IY address of the first brick of the next row
  $AE2A Start below the right half of the first brick.
@ $AE2F label=shade_cells
  $AE2F A gap casts no shadow.
  $AE35 Shade the cell below the right half of the brick.
  $AE37 Is the next cell in the last character column? That is the wall, which gets no shadow from the bricks.
  $AE3E Shade the cell on the right.
@ $AE42 label=shade_skip
  $AE42 This cell gets no shadow.
@ $AE43 label=shade_next
  $AE43 Repeat for the rest of the row.
  $AE48
@ $AE49 label=unused_brick_shadow
c $AE49 Draw a stippled shadow under one row of bricks
D $AE49 Draws into the screen buffer, in the cell below the right half of each brick and in the cell to the right of that. No jump to this code was found.
N $AE49 #UDGTABLE { #PUSHS #POKES$6200,$06;$6201,$0F;$6202,$C3;$6203,$49;$6204,$AE;$ADFC,$00;$ADFD,$62#PLAYFIELD(0)#SCR3,8,9,16,4(stippled_shadow)#POPS#POPS } TABLE#
R $AE49 I:B number of places in the row
R $AE49 I:IY address of the first brick of the row
  $AE49 Start below the right half of the first brick.
@ $AE4E label=shadow_brick
  $AE4E Draw the shadow unless there is a gap in the brick's place.
  $AE57 A brick is two character columns wide.
  $AE5A Repeat for the rest of the row.
  $AE5F
@ $AE60 label=shadow_cells
@ $AE60 keep
  $AE60 Take the two masks. Each clears every other pixel, and the second clears the ones that the first leaves.
  $AE63 Start with the cell below the right half of the brick.
  $AE67 Stop a shadow that starts under the left half of the last brick. A shadow always starts under a right half, so the test never holds.
  $AE6D Continue with the cell on the right, which is the wall after the last brick.
@ $AE6F label=shadow_cell
  $AE6F Set the count of pairs of pixel rows in the cell.
@ $AE71 label=shadow_pixel_rows
  $AE71 Use the first mask on one row and the second on the next.
  $AE81
@ $AE82 label=draw_brick
@ $AE82 ssub=LD (draw_brick_sp+1),SP
c $AE82 Draw a brick in the screen buffer
D $AE82 Draws the brick in its color and clears the pixels around it.
R $AE82 I:IY address of the brick
R $AE82 I:HL screen buffer address of the brick
  $AE82 The stack pointer reads the picture later on, so keep its value.
  $AE86 Clear the pixel row above the brick.
@ $AE87 keep
  $AE91 The brick in the first column has the wall on its left.
  $AE97 Point at the character column on the left.
@ $AE9E label=clear_left_pixels
  $AE9E Clear the last pixel of each row, next to the brick.
  $AEA3 Return to the brick.
@ $AEA4 label=draw_brick_picture
  $AEA4 Every brick has the same picture.
@ $AEAC label=draw_brick_pixels
  $AEAC Draw one pixel row, two bytes from the stack pointer, and go down to the next.
@ $AEB4 label=draw_brick_sp
  $AEB4 The operand holds the stack pointer of the caller.
  $AEB7 Keep the place of the brick in the row for its attributes.
  $AEB8 Clear the pixel row below the brick.
  $AEBB The brick in the last column has the wall on its right.
  $AEC2 Point at the character column on the right, in the bottom pixel row of the brick.
@ $AEC3 keep
@ $AEC9 label=clear_right_pixels
  $AEC9 Clear the first pixel of each row, next to the brick, from the bottom up.
@ $AECE label=color_brick
  $AECE Add the brick's character column to the attribute position of the row. That position lies below the right half of the first brick, in character column 2.
@ $AED6 keep
  $AED6 Go up one character row and back two columns, to the brick.
@ $AEE0 ssub=LD HL,brick_attrs-1
  $AEDB The kind of brick, counted from 1, selects the attribute.
  $AEE6 Color both cells of the brick.
  $AEEB
@ $AEEC label=brick_attrs
b $AEEC Brick attributes
D $AEEC One attribute per kind of brick, from 1 to 15.
N $AEEC #UDGTABLE { #UDGARRAY26,,2,2($AEFF-$AF00;$AEFF-$AF00;$AEFF-$AF00;$AEFF-$AF00;$AEFF-$AF00;$AEFF-$AF00;$AEFF-$AF00;$AEFF-$AF00;$AEFF-$AF00;$AEFF-$AF00;$AEFF-$AF00;$AEFF-$AF00;$AEFF-$AF00)[$AEECx2;$AEEDx2;$AEEEx2;$AEEFx2;$AEF0x2;$AEF1x2;$AEF2x2;$AEF3x2;$AEF4x2;$AEF6x2;$AEF7x2;$AEF8x2;$AEF9x2](brick_attrs) } TABLE#
B $AEEC,15,1
  $AEEC Bright white on bright red
  $AEED Bright white on bright blue
  $AEEE Bright white on bright magenta
  $AEEF Black on green
  $AEF0 Black on bright yellow
  $AEF1 Bright white on black
  $AEF2 Bright white on bright red
  $AEF3 Bright white on bright magenta
  $AEF4 Bright white on bright blue
  $AEF5 Unused
  $AEF6 Bright white on black
  $AEF7 Bright white on bright red
  $AEF8 Bright white on bright blue
  $AEF9 Bright white on bright magenta
  $AEFA Unused
@ $AEFB label=brick_row_buf_addr
g $AEFB Brick row draw position
D $AEFB Where the row of bricks that the game draws now and its shadow start.
W $AEFB,2 Address of the first brick in the screen buffer
@ $AEFD label=brick_row_attr_addr
W $AEFD,2 Address of its shadow in the attribute buffer
@ $AEFF label=pic_brick
b $AEFF Brick
N $AEFF #UDGTABLE { #UDGARRAY2,,3,2($AEFF-$AF00)[$AEF1x2](pic_brick) } TABLE#
B $AEFF,16,2 Pixel rows
@ $AF0F label=pic_brick_shimmer_1
b $AF0F Brick shimmer, frame 1
N $AF0F #UDGTABLE { #UDGARRAY2,,3,2($AF0F-$AF10)[$AEF2x2](pic_brick_shimmer_1) } TABLE#
B $AF0F,16,2 Pixel rows
@ $AF1F label=pic_brick_shimmer_3
b $AF1F Brick shimmer, frame 3
N $AF1F #UDGTABLE { #UDGARRAY2,,3,2($AF1F-$AF20)[$AEF2x2](pic_brick_shimmer_3) } TABLE#
B $AF1F,16,2 Pixel rows
@ $AF2F label=pic_brick_shimmer_5
b $AF2F Brick shimmer, frame 5
N $AF2F #UDGTABLE { #UDGARRAY2,,3,2($AF2F-$AF30)[$AEF2x2](pic_brick_shimmer_5) } TABLE#
B $AF2F,16,2 Pixel rows
@ $AF3F label=pic_brick_shimmer_6
b $AF3F Brick shimmer, frame 6
N $AF3F #UDGTABLE { #UDGARRAY2,,3,2($AF3F-$AF40)[$AEF2x2](pic_brick_shimmer_6) } TABLE#
B $AF3F,16,2 Pixel rows
@ $AF4F label=pic_brick_shimmer_2
b $AF4F Brick shimmer, frame 2
N $AF4F #UDGTABLE { #UDGARRAY2,,3,2($AF4F-$AF50)[$AEF2x2](pic_brick_shimmer_2) } TABLE#
B $AF4F,16,2 Pixel rows
@ $AF5F label=pic_brick_shimmer_4
b $AF5F Brick shimmer, frame 4
N $AF5F #UDGTABLE { #UDGARRAY2,,3,2($AF5F-$AF60)[$AEF2x2](pic_brick_shimmer_4) } TABLE#
B $AF5F,16,2 Pixel rows
@ $AF6F label=brick_shimmer_frames
w $AF6F Brick shimmer animation
N $AF6F #UDGTABLE { #UDGARRAY2,,3,2($AF0F-$AF10)[$AEF2x2](*shimmer_1)#UDGARRAY2,,3,2($AF4F-$AF50)[$AEF2x2](*shimmer_2)#UDGARRAY2,,3,2($AF1F-$AF20)[$AEF2x2](*shimmer_3)#UDGARRAY2,,3,2($AF5F-$AF60)[$AEF2x2](*shimmer_4)#UDGARRAY2,,3,2($AF2F-$AF30)[$AEF2x2](*shimmer_5)#UDGARRAY2,,3,2($AF3F-$AF40)[$AEF2x2](*shimmer_6)#UDGARRAY2,,3,2($AEFF-$AF00)[$AEF2x2](*shimmer_7)#FRAMES(shimmer_1,4;shimmer_2,4;shimmer_3,4;shimmer_4,4;shimmer_5,4;shimmer_6,8;shimmer_7,100)(pic_brick_shimmer) } TABLE#
W $AF6F,16,2 Frames
W $AF7F,2 End of the list
@ $AF81 label=score_left_bricks
c $AF81 Score the bricks left on the round
D $AF81 Awards the points of every breakable brick still in the round. In Double Play the two players take turns to receive them.
@ $AF86 ssub=LD (hit_brick_row+1),A
  $AF81 Start in the top row. In Double Play, the left player scores first.
  $AF8C Set the count of rows.
@ $AF8E label=tally_row
  $AF8E Set the count of places in a row.
@ $AF90 label=tally_brick
  $AF90 Neither a gap nor an unbreakable brick scores.
  $AF98 Give the points for the brick.
  $AF9B Show the result.
  $AF9E In Double Play, the next brick is for the other player.
@ $AFA6 label=tally_next
  $AFA6 Play one step of the queued sounds.
  $AFAD Wait a moment, after a gap as well.
  $AFB2 Repeat for the rest of the row.
@ $AFB7 ssub=LD A,(hit_brick_row+1)
@ $AFBB ssub=LD (hit_brick_row+1),A
  $AFB7 Go down one row, where a brick scores less.
  $AFC1
@ $AFC2 label=score_brick
@ $AFC2 ssub=LD A,(hit_brick_row+1)
c $AFC2 Score a brick
D $AFC2 Adds the points of one brick to the score, and doubles them for a metal brick.
R $AFC2 I:IY address of the brick in the layout
  $AFC2 Look up the points for the row of the brick.
  $AFCF A normal brick scores them once.
  $AFD9 A metal brick scores them twice. The sum is decimal.
@ $AFE4 label=brick_points
b $AFE4 Points for a brick by row
D $AFE4 The points of a normal brick for each row of the round, from the top. Each value is two BCD bytes, the high byte first.
B $AFE4,2 120 points
B $AFE6,2 110 points
B $AFE8,2 100 points
B $AFEA,2 90 points
B $AFEC,2 80 points
B $AFEE,2 70 points
B $AFF0,2 60 points
B $AFF2,2 50 points
B $AFF4,2 40 points
B $AFF6,2 30 points
B $AFF8,2 20 points
B $AFFA,2 10 points
@ $AFFC label=hit_bricks
c $AFFC Test an object against the bricks
D $AFFC Bounces a ball or an alien off the first brick that it touches, and stops a bullet there. A ball or a bullet can break the brick, and a ball with Smash then flies on.
R $AFFC I:IX address of the object record
  $AFFC No brick touched so far.
  $B000 The bricks fill only the upper part of the playfield.
  $B00C Take the first brick of the layout.
N $B010 An object touches a row when the top of the row lies inside the object. It also touches the row when its own top edge lies in the row. Except for the last row, the first pixel row below counts too.
  $B010 Start with the top row.
@ $B018 label=find_row
  $B018 Is the object's top edge below the top of the row?
  $B01E It is not. Take the row if its top lies inside the object.
@ $B025 label=find_row_from_below
  $B025 Take the row unless the object starts more than a brick's height below its top.
@ $B029 label=find_row_next
  $B029 Try the next row down.
  $B032
@ $B033 label=row_found
@ $B034 ssub=LD (hit_brick_row+1),A
  $B033 Keep the row, which decides the points.
@ $B03E ssub=LD (brick_overlap_y+1),A
  $B037 Keep the distance from the top of the row to the object's bottom edge.
  $B041 The first column starts beside the left wall.
@ $B049 label=find_column
  $B049 Step one brick to the right until the object's left edge falls in the column.
@ $B055 label=column_found
@ $B055 ssub=LD (brick_overlap_x+1),A
  $B055 Keep the distance from the object's left edge to the next column, as a negative number.
N $B058 The search looks at up to four places and takes the first one with a brick: top left, top right, bottom left, bottom right.
  $B058 Assume that the brick is open on all four sides.
  $B05B Is there a brick at the top left?
  $B061 The last column has no neighbor on the right.
  $B066 Does the object also reach the next column? An object that ends right beside it counts.
@ $B069 label=brick_overlap_x
  $B069 The operand holds that negative distance. With the width of the object added, a carry means yes.
  $B06D Note that the object reaches two columns.
  $B06F Is there a brick at the top right?
  $B07C No brick there either. Go back to the left column.
@ $B07F label=look_below
  $B07F There is nothing below the last row.
  $B083 Point at the next row down.
@ $B087 label=brick_overlap_y
  $B087 The operand holds the distance from the top of the row just searched to the object's bottom edge. Leave if that falls short of the next row.
  $B091 Keep the number of that row, which decides the points.
@ $B093 ssub=LD A,(hit_brick_row+1)
@ $B097 ssub=LD (hit_brick_row+1),A
  $B08B Go down to that row in the layout.
  $B09A Is there a brick at the bottom left?
  $B0A0 Leave if the object reaches one column only.
  $B0A3 Leave if there is no brick at the bottom right.
@ $B0AE label=brick_found
@ $B0AE ssub=LD (hit_brick_xy+1),HL
  $B0AE Keep the position of the brick.
@ $B0B8 ssub=LD (xy_before_hit+1),HL
  $B0B1 Keep the position of the object before the bounce.
N $B0BC A side is open when neither a brick nor a side wall covers it. The game holds the open sides as four bits. #TABLE(default) { =h Bit | =h Side } { 0 | Left } { 1 | Right } { 2 | Top } { 3 | Bottom } TABLE#
  $B0BC The wall covers the right side of the last column.
  $B0C3 Does a brick cover the right side?
@ $B0C9 label=close_right
  $B0C9 The right side is not open.
@ $B0CB label=check_left
  $B0CB The wall covers the left side of the first column.
  $B0CF Does a brick cover the left side?
@ $B0D5 label=close_left
  $B0D5 The left side is not open.
@ $B0D7 label=check_top
  $B0D7 The top row is open above.
  $B0DC Does a brick cover the top?
  $B0E2 The top is not open.
@ $B0E4 label=check_bottom
  $B0E4 The last row is open below.
  $B0E8 Does a brick cover the bottom?
  $B0EE The bottom is not open.
@ $B0F0 label=sides_known
@ $B0F1 ssub=LD (hit_brick_faces+1),A
  $B0F0 Keep the open sides. They set the size of the gap if the brick breaks.
  $B0F4 A bullet always hits the bottom.
@ $B101 ssub=LD (heading_before_hit+3),A
  $B0FE Keep the heading of the object before the bounce.
N $B104 The heading of the object rules out the top or the bottom, and the left or the right.
  $B104 On the way down, rule out the bottom.
@ $B10C label=heading_up
  $B10C On the way up, rule out the top.
@ $B10E label=check_sideways
  $B10E On the way right, rule out the right side.
@ $B11A label=heading_left
  $B11A On the way left, rule out the left side.
@ $B11C label=pick_side
  $B11C Up to two sides remain.
@ $B11D label=pick_left
N $B11D Each shift moves the bit of one side into the carry flag. The zero flag then tells whether that side is the only one.
  $B11D The left side takes the hit if it is the only one. With a second side, the overlaps decide.
@ $B128 label=pick_right
  $B128 The right side takes the hit if it is the only one. With a second side, the overlaps decide.
@ $B131 label=pick_top
  $B131 The top takes the hit if it remains. Otherwise the bottom does, even when no side remains.
@ $B13B label=compare_sides
  $B13B One of the two sides is the left or the right. Is it the left?
N $B13F At a corner, the side that the object overlaps less takes the hit. Equal overlaps go to the left or right side.
  $B13F Overlap on the left: from the brick's left edge to the object's right edge
@ $B148 label=overlap_right
  $B148 Overlap on the right: from the object's left edge to the brick's right edge
@ $B14E label=overlap_vertical
  $B14E Is the other side the top?
  $B153 Overlap at the top: from the top of the brick to the bottom of the object
@ $B15C label=overlap_bottom
  $B15C Overlap at the bottom: from the top of the object to the bottom of the brick
@ $B162 label=compare_overlaps
  $B162 Is the sideways overlap no larger than the other? Then only the left or the right side remains.
  $B16B The sideways overlap is larger, so only the top or the bottom remains.
@ $B171 label=hit_left_side
  $B171 Set the object against the left side.
  $B178 Reverse its sideways motion.
@ $B17E label=hit_right_side
  $B17E Set the object against the right side.
  $B184 Reverse its sideways motion.
@ $B18A label=hit_top_side
  $B18A Set the object on top of the brick.
  $B191 Reverse its vertical motion.
@ $B197 label=hit_bottom_side
  $B197 Set the object under the brick.
  $B19D Reverse its vertical motion. The heading of a bullet has no effect.
@ $B1A3 label=report_hit
  $B1A3 Tell the caller that the object touched a brick.
  $B1A8 Is it a ball?
  $B1B1 Is it a bullet?
  $B1B5 Any other object except an alien is done.
  $B1BA An alien glides to its place against the brick.
@ $B1C3 label=xy_before_hit
  $B1C3 The operand holds the position of the object before the bounce. The glide starts there.
  $B1CC
@ $B1CD label=bullet_hits
  $B1CD Turn the bullet into its blast, in line with a character column.
@ $B1E7 label=ball_hits
  $B1E7 An unbreakable brick withstands every ball, even with Smash.
  $B1ED With Smash on either bat, any other brick breaks at once.
@ $B1FB label=test_strength
  $B1FB Does this hit break the brick?
  $B202 An unbreakable brick keeps its strength.
  $B208 The next hit breaks the metal brick.
@ $B20C label=start_shimmer
@ $B20C ssub=LD HL,(hit_brick_xy+1)
  $B20C The brick stays. Start at the first shimmer slot.
@ $B21A label=find_shimmer_slot
  $B21A Is the slot free?
  $B220 Try the next one. With no slot free, the brick only makes a sound.
@ $B226 label=fill_shimmer_slot
  $B226 Keep the brick's place on the screen.
  $B230 Keep its place in the screen buffer.
  $B23A Start the shimmer from its first step.
  $B23D Keep its place in the layout.
@ $B246 label=sound_solid_hit
  $B246 Queue the sound of a brick that does not break. It replaces any sound in the last slot.
  $B258
@ $B259 label=break_brick
  $B259 One brick fewer to break in the round.
  $B260
  $B263 The next steps are for a ball only.
  $B26C Restart the ball's count toward a turn.
  $B274 Does either bat hold Smash?
@ $B282 label=smash_through
@ $B282 ssub=LD HL,(xy_before_hit+1)
  $B282 With Smash the ball does not bounce. Give it back its position.
@ $B28B label=heading_before_hit
  $B28B The operand holds the heading before the bounce. Give that back as well.
@ $B28F label=hit_brick_xy
  $B28F The operand holds the position of the brick in pixels, X in the low byte and Y in the high byte.
@ $B292 label=hit_brick_faces
  $B292 The operand holds the open sides of the brick.
N $B294 The background replaces the brick. Every brick also blanks the pixels around it, so the gap grows by one step on each open side.
  $B294 Start with the area of the brick.
  $B297 On an open left side, take in the character column to the left.
@ $B29C label=grow_right
  $B29C On an open right side, take in the character column to the right.
@ $B2A0 label=grow_up
  $B2A0 On an open top, take in the pixel row above.
@ $B2A5 label=grow_down
  $B2A5 On an open bottom, take in the pixel row below.
@ $B2A9 label=find_background
@ $B2A9 ssub=LD DE,screen_buffer+$1202
  $B2A9 The clear playfield under the bricks supplies the background, a pattern of 16×16 pixels.
@ $B2AC label=hit_brick_row
  $B2AC The operand holds the row of the brick. The second row from the top and every other row after it take the lower half of the pattern.
  $B2B2 Five of the sixteen values of the low four bits of a random byte call for a prize.
  $B2C2 A bullet breaks a brick without a sound.
  $B2CB Queue the sound of a broken brick.
@ $B2D8 label=next_changed_area
  $B2D8 The operand holds the next free place in the list of changed screen areas. Put the gap there.
  $B2E8 Find the gap in the screen buffer.
  $B2ED Count the new area.
  $B2F4 A gap that starts above the brick needs the background from one pixel row higher.
@ $B2FF label=match_column
  $B2FF An even character column takes the left half of the pattern.
@ $B304 ssub=LD (brick_gap_buf+1),HL
  $B304 Keep the top of the gap.
  $B308 Does the gap have a pixel row above the brick?
  $B313 Copy that row over the width of the brick alone.
  $B31F Go down to the brick itself.
@ $B329 label=copy_gap
@ $B329 ssub=LD (brick_gap_body_buf+1),DE
  $B329 Keep the left end of the gap in the brick's top pixel row.
@ $B331 ssub=LD (brick_gap_skip+1),A
@ $B335 ssub=LD (brick_gap_width+1),A
  $B32E Set the width of the copy and the step to the next row.
@ $B33C label=copy_gap_row
  $B33C Set the count of pixel rows aside.
@ $B33D label=brick_gap_width
  $B33D Copy one pixel row of the background over the brick. The operand holds the width of the gap in bytes.
@ $B341 label=brick_gap_skip
  $B341 The operand holds the rest of the screen width in bytes. Step over it in the background and in the gap.
  $B34B Does the gap have a pixel row below the brick?
@ $B35D label=find_lower_row
  $B35D Step over the extra column on the left, if there is one.
@ $B365 label=copy_lower_row
  $B365 Copy the row over the width of the brick alone.
@ $B369 label=check_right_wall
  $B369 Is the gap beside the right wall?
@ $B370 ssub=LD HL,screen_buffer+$065E
N $B370 A blank pixel column separates the playfield from each thick part of a side wall. Two of these parts reach the rows of bricks.
  $B370 Take the last pixel column of the playfield.
@ $B377 label=check_left_wall
  $B377 Is the gap beside the left wall?
@ $B37B ssub=LD HL,screen_buffer+$0641
  $B37B Take the first pixel column of the playfield.
@ $B380 label=clear_wall_gap
  $B380 Set the count of pixel rows in the upper thick part.
  $B382 Set the step to one pixel row.
@ $B385 label=clear_upper_part
  $B385 Clear the pixels beside the upper part.
  $B38B Go down to the lower thick part.
@ $B394 label=clear_lower_part
  $B394 Clear the pixels beside the lower part.
@ $B39A label=restore_borders
@ $B39A ssub=LD DE,(hit_brick_xy+1)
  $B39A Take the position of the brick.
N $B39E The copy also covered the blank pixels around the neighbor bricks. The rest of the work on the gap blanks them again.
  $B39E The last row has no bricks below it.
  $B3A6 Point at the pixel row below the brick and at the brick's own bottom row.
  $B3AD Is there a brick at the lower left?
  $B3B8 Blank the pixel at the corner.
  $B3BA Does the gap have an extra column on the left?
  $B3BE Blank the bottom row of that column.
@ $B3C1 label=border_lower_right
  $B3C1 Is there a brick at the lower right?
  $B3CB Point at the end of the gap on the right.
  $B3D2 Blank the pixel at the corner.
  $B3D4 Does the gap have an extra column on the right?
  $B3D8 Blank the bottom row of that column.
@ $B3DA label=borders_above
  $B3DA The top row has no bricks above it.
@ $B3DF label=brick_gap_buf
  $B3DF The operand holds the top of the gap in the screen buffer.
@ $B3E2 label=brick_gap_body_buf
  $B3E2 The operand holds the left end of the gap in the brick's top pixel row, as a screen buffer address.
  $B3E5 Is there a brick at the upper left?
  $B3F2 Blank the pixel at the corner.
  $B3F4 Does the gap have an extra column on the left?
  $B3F8 Blank the top row of that column.
@ $B3FB label=border_upper_right
  $B3FB Is there a brick at the upper right?
  $B405 Blank the pixel at the corner.
  $B408 Does the gap have an extra column on the right?
  $B412 Blank the top row of that column.
@ $B414 label=border_left
N $B414 Every brick starts in an odd character column. A gap that starts in an even one, or ends in an odd one, has an extra column there. That side has no brick.
  $B414 Is there a brick on the left?
  $B423 Keep the start of the gap for the right side.
  $B424 Set the count of pixel rows in the brick.
@ $B426 label=border_left_row
  $B426 Blank the first pixel of each row.
@ $B42C label=border_right
  $B42C The wall is on the right of the last column.
  $B433 Is there a brick on the right? If so, the gap ends where the brick did.
  $B445 Go to the last character column of the gap.
  $B44C Set the count of pixel rows in the brick.
@ $B44E label=border_right_row
  $B44E Blank the last pixel of each row.
@ $B454 label=border_top
@ $B456 ssub=LD A,(hit_brick_faces+1)
  $B454 Is there a brick above?
  $B45D Blank the top pixel row over the width of the brick.
@ $B461 label=border_bottom
  $B461 Is there a brick below?
  $B465 Blank the bottom pixel row over the width of the brick.
@ $B46C label=close_changed_area
@ $B471 ssub=LD (next_changed_area+2),IX
  $B46C Move on to the next place in the list of changed areas.
@ $B477 ssub=LD HL,(hit_brick_xy+1)
  $B477 Find the attributes of the brick in the attribute buffer.
@ $B47F ssub=LD DE,(attr_buffer+$42)
N $B47F Each brick shades the cell below its right half and the cell to the right of that, except in the wall. A shaded cell is not bright.
  $B47F Take the attributes of the gap from two cells at the top of the playfield.
@ $B483 ssub=LD A,(hit_brick_xy+1)
  $B483 The wall shades the left cell of the first column.
  $B48C In any other column the left cell is bright.
@ $B48E label=shade_left_cell
@ $B48E ssub=LD A,(hit_brick_xy+2)
  $B48E No brick shades the top row.
  $B495 A brick at the upper left shades the left cell.
@ $B49D label=shade_right_cell
  $B49D A brick above shades the right cell.
@ $B4A5 label=color_gap
  $B4A5 Set the attributes of the gap.
@ $B4AC ssub=LD A,(hit_brick_xy+2)
  $B4A8 The two cells in the shadow of the broken brick become bright, unless they hold bricks.
  $B4B3 There are no bricks below the last row.
@ $B4BA label=brighten_lower_cell
  $B4BA Does the cell below hold a brick?
@ $B4C2 label=brighten_next_cell
@ $B4C3 ssub=LD A,(hit_brick_xy+1)
  $B4C2 The last column has only the wall on its right.
  $B4CA Does the cell at the lower right hold a brick?
@ $B4D2 label=show_gap_colors
  $B4D2 Copy the attributes of both rows to the screen.
@ $B4D5 ssub=SUB attr_buffer/$100-ATTR_BASE/$100
  $B4E7 The place is now a gap.
  $B4EB
@ $B4EC label=print_line
c $B4EC Print a line of text
D $B4EC Prints the line in its own color.
D $B4EC The line format is a sequence of bytes. #TABLE(default) { =h Offset | =h Contents } { 0 | X in pixels, rounded down to a character column } { 1 | Y in pixels of the bottom row of the characters } { 2 | Attribute } { 3 | Number of characters in bits 0–5. Their height doubles if bit 7 is set and bit 6 is clear } { 4 on | Characters, each as its position in the #R$6A15(game font) } TABLE#
R $B4EC I:DE address of the line of text
R $B4EC O:DE address after the line of text
  $B4EC Take the position and the attribute.
  $B4F5 Take the byte with the length and the height.
@ $B4F9 ssub=LD (char_height_jump+1),A
  $B4F8 Start from characters of normal height, which need one character row of attributes.
  $B500 The attributes cover the width of the text.
  $B506 Does the line ask for double height?
@ $B510 ssub=LD (char_height_jump+1),A
  $B50E Characters of double height need two character rows of attributes. No line of text in the game asks for them.
  $B518 This jump leads to the next instruction.
@ $B51A label=print_line_color
  $B51A Color the character row that holds the third pixel row above the bottom one. At least half of a character of normal height lies in it.
  $B524 Find the place of the first character on the screen.
  $B52D Set the count of characters.
@ $B531 label=print_next_char
  $B531 Print one character after another, from left to right.
  $B539
@ $B53A label=print_char
c $B53A Print a character
D $B53A Replaces the pixels on the screen with those of the character, and leaves the attribute alone.
R $B53A I:DE address of the character
R $B53A I:HL screen address of the bottom row of the character
R $B53A O:DE unchanged
R $B53A O:HL screen address for the next character to the right
  $B53A Take the character.
@ $B546 ssub=LD DE,font+5
  $B53C Find the glyph in the font, at 6 bytes per glyph. Start from its bottom pixel row.
  $B54A Keep the place on the screen.
  $B54D Set the count of pixel rows in the glyph.
@ $B54F label=char_height_jump
  $B54F The #R$B4EC(line printer) points this jump at the loop for the height of the line.
@ $B551 label=draw_char_normal
  $B551 Draw the glyph from the bottom row up.
  $B559 Move on to the next character column.
  $B55C
@ $B55D label=draw_char_tall
  $B55D Draw the glyph from the bottom row up, with each of its rows on two pixel rows.
  $B56A Move on to the next character column.
  $B56D
@ $B56E label=pixel_row_up
c $B56E Move a screen address up one pixel row
R $B56E I:HL screen address
R $B56E O:HL screen address one pixel row higher
  $B56E Inside a character row, the pixel row above is one page lower.
  $B573 Go to the character row above. If the low byte wraps, that row is in the next third up, and the page is already right.
  $B578 Otherwise the row is in the same third. Go to its bottom pixel row.
  $B57C
@ $B57D label=get_screen_addr
c $B57D Get the screen address of a position
R $B57D I:L X in pixels
R $B57D I:H Y in pixels
R $B57D O:HL screen address of the byte that holds the pixel
  $B57D The low byte holds the character column in bits 0–4 and the character row within its third in bits 5–7.
  $B590 The high byte holds the pixel row within the character row in bits 0–2 and the third in bits 3–4.
  $B5A3
@ $B5A4 label=get_attr_addr
c $B5A4 Get the attribute address of a position
R $B5A4 I:L X in pixels
R $B5A4 I:H Y in pixels
R $B5A4 O:HL address of the attribute on the screen
  $B5A4 Address = start of the attributes + character row × 32 + character column. The shifts move the low bits of the character row into the low byte.
  $B5BA
@ $B5BB label=add_a_to_hl
c $B5BB Add A to HL
R $B5BB I:A number to add, 0–255
R $B5BB I:HL number to add it to
R $B5BB O:HL sum of the two numbers
  $B5BB Add to the low byte.
  $B5BE Carry into the high byte.
  $B5BF
@ $B5C0 label=draw_pixels_to_buf
c $B5C0 Draw a picture to the screen buffer
D $B5C0 Draws the pixels of the picture, without the rows that fall above the top of the screen.
R $B5C0 I:L X in pixels of the left edge
R $B5C0 I:H Y in pixels of the bottom row
R $B5C0 I:DE address of the picture: width in bytes, height in pixel rows, then the pixels from the bottom row up
R $B5C0 O:DE address of the attributes that follow the pixels
R $B5C0 O:HL unchanged
  $B5C0 Find the bottom row in the screen buffer.
@ $B5C5 ssub=LD (buf_pixels_width+1),A
@ $B5CA ssub=LD (buf_pixels_step+1),A
  $B5C4 Set the width, and the step from the last byte of a row to the first byte of the row above.
  $B5CD Are there at least two pixel rows above the picture?
  $B5D4 Set the count of rows so that the picture starts at the top of the screen.
@ $B5D6 label=buf_pixels_rows
  $B5D6 Set the count of rows.
@ $B5D8 label=buf_pixels_width
  $B5D8 The operand holds the width of the picture.
@ $B5DA label=buf_pixels_byte
  $B5DA Copy one row.
  $B5E0 Go back to the last byte of the row.
@ $B5E2 label=buf_pixels_step
  $B5E2 The operand holds the step.
  $B5E8 The row above starts on the page before.
@ $B5E9 label=buf_pixels_next_row
  $B5E9 Repeat for the next row.
  $B5EC Is this the top bar at a side of the border? No other picture has its bottom row at this height.
  $B5F1 Skip the rows of the bar that fall above the screen, to reach its attributes.
  $B5F6 The attributes are on the next page.
  $B5F7
@ $B5F8 label=draw_pixels_to_screen
c $B5F8 Draw a picture on the screen
D $B5F8 Draws the pixels of the picture and leaves the attributes alone.
R $B5F8 I:L X in pixels of the left edge
R $B5F8 I:H Y in pixels of the bottom row
R $B5F8 I:DE address of the picture: width in bytes, height in pixel rows, then the pixels from the bottom row up
  $B5F8 Find the bottom row on the screen.
@ $B5FD ssub=LD (screen_pixels_width+1),A
  $B5FC Set the width.
  $B600 Set the count of rows.
@ $B604 label=screen_pixels_row
  $B604 Keep the start of the row.
@ $B605 label=screen_pixels_width
  $B605 The operand holds the width of the picture.
@ $B607 label=screen_pixels_byte
  $B607 Copy one row.
  $B60D Repeat for the row above.
  $B614 Restore the position.
  $B615
@ $B616 label=line_attrs_width
g $B616 Attribute block behind a line of text
B $B616,1 Width in character cells
@ $B617 label=line_attrs_height
B $B617,1 Height in character cells
@ $B618 label=line_attrs_value
B $B618,1 Attribute
@ $B619 label=fill_line_attrs
c $B619 Color a line of text
N $B619 This routine continues into #R$B61C.
R $B619 I:L X in pixels of the left edge
R $B619 I:H Y in pixels within the bottom character row
R $B619 O:HL unchanged
  $B619 Take the size and the attribute of the line.
@ $B61C label=fill_attrs
c $B61C Color a rectangle of the screen
R $B61C I:L X in pixels of the left edge
R $B61C I:H Y in pixels within the bottom character row
R $B61C I:DE address of the width and the height in character cells, then the attribute
  $B61C Find the attribute of the bottom left cell.
@ $B621 ssub=LD (attrs_width+1),A
@ $B627 ssub=LD (attrs_step+1),A
  $B620 Set the width, and the negative step from the last cell of a row to the first cell of the row above.
  $B62A Set the count of rows.
@ $B62F ssub=LD (attrs_value+1),A
  $B62D Set the attribute.
@ $B632 label=attrs_width
  $B632 The operand holds the width of the rectangle.
@ $B634 label=attrs_value
  $B634 Fill one row. The second operand holds the attribute.
  $B639 Go back to the last cell of the row.
@ $B63A keep
@ $B63A label=attrs_step
  $B63A The low byte of the operand holds the step.
  $B63E Repeat for the row above.
  $B641 Restore the position.
  $B642
@ $B643 label=draw_attrs_to_buf
c $B643 Draw the attributes of a picture to the buffer
D $B643 The top bar at each side of the border starts above the screen. One of its attributes therefore lands in front of the attribute buffer.
R $B643 I:L X in pixels of the left edge
R $B643 I:H Y in pixels of the bottom row of the picture
R $B643 I:DE address of the attributes: width and height in character cells, then the attributes from the bottom row up
R $B643 O:DE address after the attributes
R $B643 O:HL unchanged
  $B643 Find the bottom left cell in the attribute buffer.
@ $B648 ssub=LD (buf_attrs_width+1),A
@ $B64D ssub=LD (buf_attrs_step+1),A
  $B647 Set the width, and the step from the last cell of a row to the first cell of the row above.
  $B650 Set the count of rows.
@ $B654 label=buf_attrs_width
  $B654 The operand holds the width in character cells.
@ $B656 label=buf_attrs_cell
  $B656 Copy one row of attributes.
  $B65C Go back to the last cell of the row.
@ $B65E label=buf_attrs_step
  $B65E The operand holds the step.
  $B664 The row above starts on the page before.
@ $B665 label=buf_attrs_next_row
  $B665 Repeat for the next row.
  $B668 Restore the position.
  $B669
@ $B66A label=for_each_object
@ $B66A ssub=LD (object_routine_call+1),HL
c $B66A Run a routine on every object in play
D $B66A Passes over the empty slots, but not over an object marked for removal.
R $B66A I:HL address of the routine, which takes the address of the object in IX
  $B66A Set the routine to call.
  $B66D Start at the slot of ball 1, the first one.
@ $B673 label=visit_object
  $B673 Is the slot in use? The addition drops the mark for removal, so only an empty slot gives 0.
@ $B678 label=object_routine_call
  $B678 The operand holds the address of the routine.
  $B67B Repeat for the next slot.
  $B683
@ $B684 label=set_object_buf_addr
c $B684 Set the buffer address of an object
R $B684 I:IX address of the object record
  $B684 Find the whole pixel that the object is at. The fractions do not count.
  $B68D Keep the address, high byte first.
  $B693
@ $B694 label=shimmer_hit_bricks
c $B694 Animate the shimmer of the hit bricks
  $B694 Start at the first shimmer slot.
@ $B69A label=shimmer_slot
  $B69A Draw the shimmer if the slot is in use.
  $B6A1 Repeat for the next slot.
  $B6A8
@ $B6A9 label=draw_brick_shimmer
c $B6A9 Draw one step of a brick shimmer
D $B6A9 Draws the brick on the screen and in the screen buffer. The slot becomes free after the last step, or as soon as the brick is gone.
R $B6A9 I:A animation step, 1–15
R $B6A9 I:IY address of the shimmer slot
  $B6A9 Is the brick still there?
  $B6B3 It broke during the shimmer. Free the slot.
  $B6B7
@ $B6B8 label=pick_shimmer_frame
@ $B6BC ssub=LD HL,brick_shimmer_frames-2
  $B6B8 Each entry of the animation lasts two steps, so steps 1 and 2 take the first one. Step 15 alone takes the last, which is the plain brick.
  $B6C6 Find the brick on the screen and in the screen buffer.
  $B6D2 The bottom pixel row is blank in every frame, so leave it out.
@ $B6D4 label=shimmer_frame_row
  $B6D4 Draw one pixel row in both places.
  $B6DE Go down one pixel row in both places.
  $B6E5 Repeat for the next pixel row.
  $B6E9 Go on to the next step. After the last step the count returns to 0, which frees the slot.
  $B6F3
@ $B6F4 label=brick_shimmers
s $B6F4 Shimmers of the hit bricks
D $B6F4 Five slots of 7 bytes, one for each shimmer after a hit. #R$AFFC fills a slot.
N $B6F4 #TABLE(default) { =h Offset | =h Contents } { 0 | Animation step from 1 to 15, or 0 for a free slot } { 1–2 | Screen address of the brick } { 3–4 | Screen buffer address of the brick } { 5–6 | Address of the brick in the layout } TABLE#
S $B6F4,35 Shimmers
@ $B717 label=show_changed_areas
c $B717 Copy the gaps of the broken bricks to the screen
D $B717 Copies each changed area from the screen buffer to the screen. The list of changed areas is empty on return.
N $B717 #UDGTABLE { #HTML(<img src="../images/clips/brick-break.png" alt="Broken brick" />) } TABLE#
R $B717 I:A number of changed areas, at least 1
  $B717 Start with the first area.
@ $B71C label=show_changed_area
  $B71C Copy one area.
  $B72C Repeat for the next area.
  $B734 Empty the list.
@ $B73B ssub=LD (next_changed_area+2),HL
  $B738 The next gap goes to the start of the list.
  $B73E
@ $B73F label=play_shimmer_sound
c $B73F Play the shimmer sound once
D $B73F Plays the sound if the round has an unbreakable or unhit metal brick. One call switches the routine off, with or without a sound.
  $B73F This instruction does nothing while the routine is on. A RET takes its place to switch the routine off.
@ $B742 ssub=LD (play_shimmer_sound),A
  $B740 Switch the routine off for the next call.
  $B745 Start at the first place of the layout.
@ $B74A label=find_solid_brick
  $B74A Is there an unbreakable or unhit metal brick?
  $B74F Try the next place.
  $B752 There is none, so nothing shimmers.
@ $B754 label=sound_shimmer
  $B754 The sound switches interrupts on, so give #REGiy the #R$B793(value for the ROM interrupt routine).
  $B758 The sound is that of a brick that does not break. It uses the first sound slot.
  $B761 Switch interrupts off again.
@ $B764 label=shimmer_sound_done
  $B764
@ $B765 label=shimmer_layout
c $B765 Shimmer the unbreakable and unhit metal bricks
D $B765 Runs the shimmer once across all these bricks at the same time.
N $B765 #UDGTABLE { #HTML(<img src="../images/clips/shimmer.png" alt="Shimmer before the serve" />) } TABLE#
@ $B766 ssub=LD (play_shimmer_sound),A
  $B765 Switch the shimmer sound on.
  $B769 Start with the first frame.
@ $B76D label=show_shimmer_frame
  $B76D Hold the last picture for two frame interrupts. Meanwhile, #REGiy holds the #R$B793(value for the ROM interrupt routine).
  $B775 The stack pointer reads the frame, so switch interrupts off.
  $B776 Draw the frame on the bricks.
  $B779 The sound starts with the last frame before the plain brick.
  $B788 Move on to the next frame. A zero word ends the list.
  $B792
@ $B793 label=rom_iy
g $B793 IY value for the ROM interrupt routine
W $B793,2 #REGiy at the start of the program
@ $B795 label=do_nothing
c $B795 Return at once
@ $B796 label=print_lines
c $B796 Print several lines of text
R $B796 I:B number of lines
R $B796 I:DE address of the first line of text in the #R$B4EC(line format), with the others right after it
  $B796 Print one line after another.
  $B79D
@ $B79E label=msg_score_1up
b $B79E Unused 1 UP message
B $B79E,2 X and Y position in pixels
B $B7A0,1 Attribute
B $B7A1,1 Length
B $B7A2,4 "1 UP"
@ $B7A6 label=score_line
g $B7A6 Score line of the current player
D $B7A6 A line of text with six digits in the #R$B4EC(line format), except for its first word. #R$B9B1 fills in the address there. Before that, the word holds the X and Y of the line.
W $B7A6,2 Address of the first digit in the screen buffer
B $B7A8,1 Attribute
B $B7A9,1 Length
@ $B7AA label=score_line_zeros_1
B $B7AA,2 First two digits, always 0
@ $B7AC label=score_line_zeros_2
B $B7AC,2 Middle two digits, always 0
@ $B7AE label=score_line_zeros_3
B $B7AE,2 Last two digits, always 0
@ $B7B0 label=msg_high_score
b $B7B0 Unused HI message
B $B7B0,2 X and Y position in pixels
B $B7B2,1 Attribute
B $B7B3,1 Length
B $B7B4,2 "HI"
@ $B7B6 label=high_score_line
g $B7B6 High-score line
D $B7B6 Its fields follow the order of the #R$B7A6(score line of the current player). The high score takes the place of the first three characters, with two digits in each byte.
W $B7B6,2 Address of the first digit in the screen buffer
B $B7B8,1 Attribute
B $B7B9,1 Length
@ $B7BA label=high_score
B $B7BA,2 Last four digits in BCD, the low byte first
@ $B7BC label=high_score_top
B $B7BC,1 First two digits in BCD
B $B7BD,3 Unused
@ $B7C0 label=msg_score_2up
b $B7C0 Unused 2 UP message
B $B7C0,2 X and Y position in pixels
B $B7C2,1 Attribute
B $B7C3,1 Length
B $B7C4,4 "2 UP"
@ $B7C8 label=other_score_line
g $B7C8 Score line of the other player
D $B7C8 Its fields follow the order of the #R$B7A6(score line of the current player).
W $B7C8,2 Address of the first digit in the screen buffer
B $B7CA,1 Attribute
B $B7CB,1 Length
@ $B7CC label=other_line_zeros_1
B $B7CC,2 First two digits, always 0
@ $B7CE label=other_line_zeros_2
B $B7CE,2 Middle two digits, always 0
@ $B7D0 label=other_line_zeros_3
B $B7D0,2 Last two digits, always 0
@ $B7D2 label=unused_b7d2
u $B7D2 Unused bytes
B $B7D2,2
@ $B7D4 label=pause_and_clear_attrs
c $B7D4 Pause and black out the screen
R $B7D4 I:B length of the pause, in steps of about 0.3 seconds
  $B7D4 Wait one step at a time. The first step can be shorter, because #REGd still holds a value from the caller. Every later step starts from 0, which gives the full length.
  $B7D9 The pause is over.
@ $B7DC label=pause_long
c $B7DC Pause
R $B7DC I:B length of the pause, in steps of about 0.3 seconds
  $B7DC Wait one full step at a time.
  $B7E3
@ $B7E4 label=unused_b7e4
u $B7E4 Unused bytes
B $B7E4,1
@ $B7E5 label=game_mode
g $B7E5 Game mode
B $B7E5,1 0 for 1 player, 1 for 2 players, 2 for Double Play
@ $B7E6 label=player_number
g $B7E6 Current player
B $B7E6,1 0 for player 1, 1 for player 2
@ $B7E7 label=sound_start_frame
g $B7E7 Frame counter at the start of the sound
B $B7E7,1 Low byte of the ROM frame counter, or 0 to force a change
@ $B7E8 label=lives
g $B7E8 Status of the current player
D $B7E8 In Double Play, the lives, the bricks, the layout and the round here belong to both players. The score and the controls belong to the player of bat 1.
B $B7E8,1 Lives, with the one in play included
@ $B7E9 label=bricks_left
B $B7E9,1 Breakable bricks left in the round
@ $B7EA label=layout_number
B $B7EA,1 Layout number, 0 for the first and 14 for the last
@ $B7EB label=round_number
B $B7EB,1 Round, 0 for round 1
@ $B7EC label=score
B $B7EC,1 Last two digits of the score in BCD
@ $B7ED label=score_mid
B $B7ED,1 Middle two digits of the score in BCD
@ $B7EE label=score_top
B $B7EE,1 First two digits of the score in BCD
@ $B7EF label=control_type
B $B7EF,1 Controls: 0 for keyboard, 1 for Kempston, 2 for Cursor, 3 for Interface II
@ $B7F0 label=other_lives
g $B7F0 Status of the other player
D $B7F0 The fields of the #R$B7E8(current player's status), in the same order. In Double Play, the score and the controls here belong to the player of bat 2.
B $B7F0,1 Lives, or 0 if this player is out of the game
@ $B7F1 label=other_bricks_left
B $B7F1,1 Breakable bricks left in the round
@ $B7F2 label=other_layout_number
B $B7F2,1 Layout number, 0 for the first and 14 for the last
@ $B7F3 label=other_round_number
B $B7F3,1 Round, 0 for round 1
@ $B7F4 label=other_score
B $B7F4,1 Last two digits of the score in BCD
@ $B7F5 label=other_score_mid
B $B7F5,1 Middle two digits of the score in BCD
@ $B7F6 label=other_score_top
B $B7F6,1 First two digits of the score in BCD
@ $B7F7 label=other_control_type
B $B7F7,1 Controls: 0 for keyboard, 1 for Kempston, 2 for Cursor, 3 for Interface II
@ $B7F8 label=init_serve
@ $B7F8 ssub=LD A,(serve_x+1)
c $B7F8 Set up the objects for a serve
D $B7F8 Puts every object back at its start, with one ball held on a bat. In Double Play, the serve goes to the two bats in turn.
  $B7F8 Move the serve to the other side. The place changes in every game mode, but only Double Play uses it.
@ $B7FD ssub=LD (serve_x+1),A
  $B800 Cut the rocket's sprite back to the height of a prize.
  $B805 Start with the first object in play and its start values.
@ $B80D label=reset_object
  $B80D Copy the start values of one object.
  $B812 Repeat for the next object.
@ $B815 ssub=LD (rocket_check_skip+1),A
  $B815 Let the main loop look for a rocket in flight.
  $B818 Neither bat has a gun that opens or closes.
  $B81E No changed magnet waits for its place on the screen.
  $B821 Clear the controls of both bats.
  $B827 One ball is in play.
  $B82B Is this Double Play?
  $B832 Add bat 2.
  $B837 Put each bat in its own half.
@ $B841 label=serve_x
  $B841 Put the ball over the bat that serves. The operand holds the place for this serve.
  $B846 Does bat 2 serve?
  $B84A The ball belongs to the right side.
  $B852 Bat 1 gets no prize here, but the hold for a serve replaces this value further down.
  $B857 Give bat 2 the hold for a serve.
@ $B85C keep
@ $B85C label=place_ball_on_bat
  $B85C Hold the ball for 192 passes at most, 12 pixels from the left end of its bat.
  $B862 The ball gets a heading here, but the release replaces it.
  $B864 Work out a speed that grows with the layout number. Is it below the limit?
  $B86D Stop at the limit.
@ $B86F label=set_serve_speed
  $B86F Give every serve the same speed. This value replaces the speed from the layout, which has no effect.
  $B875 Put the dots of both bats at their start position, on the way out from the ends.
  $B87D Give bat 1 the hold for a serve. In Double Play it gets this also when bat 2 serves.
  $B882 Empty the list of changed screen areas.
@ $B889 ssub=LD (next_changed_area+2),HL
  $B88C Take the prizes of the early rounds. Is this one of those rounds?
  $B896 Take the prizes of the later rounds.
@ $B899 label=copy_round_prizes
  $B899 Make this list the prizes of the round.
  $B8A1 No magnet steers a ball.
  $B8A9 Empty the sound queue.
  $B8B1 Stop the shimmers.
@ $B8B9 label=reset_bricks
c $B8B9 Put back all the bricks of a layout
R $B8B9 I:HL address of the layout's first brick
  $B8B9 Set the count of places in a layout.
@ $B8BB label=reset_brick
  $B8BB Pass over a place that never holds a brick, and over an unbreakable brick.
  $B8C4 Fill the gap again.
  $B8C8 Let the next hit break the brick.
  $B8CA A metal brick needs one hit more.
@ $B8D2 label=reset_next
  $B8D2 Repeat for the next place.
  $B8D5
@ $B8D6 label=other_bat_dots_pos
g $B8D6 Position of the dots on the other bat
B $B8D6,1 Pixels from the bat's ends, 10–34, with bit 7 set on the way back
@ $B8D7 label=swap_bat_dots
c $B8D7 Swap the dot positions of the bats
  $B8D7 Exchange the two positions.
  $B8E5
@ $B8E6 label=draw_bat_dots
@ $B8E6 ssub=LD DE,screen_buffer+$1660
c $B8E6 Draw the dots on a bat
D $B8E6 Moves two dots across the bat in the screen buffer. The dots stay equally far from the two ends, so they cross in the middle.
N $B8E6 #UDGTABLE { =h Normal bat | =h Wide bat } { #HTML(<img src="../images/clips/spr_bat_dots_normal.png" alt="Dots on the normal bat" />) | #HTML(<img src="../images/clips/spr_bat_dots_wide.png" alt="Dots on the wide bat" />) } TABLE#
R $B8E6 I:IX address of the bat record
  $B8E6 Both dots are on the seventh pixel row of the bat.
  $B8E9 Is the dot from the left end too close to the right end? This happens when the bat shrinks.
  $B8F7 Move the dots back to the end of their range, and keep their direction.
@ $B906 label=draw_left_dot
  $B906 Find the dot that counts from the left end: its byte in the screen buffer and its bit in that byte.
  $B91B Clear the pixel.
  $B91E Find the dot that counts from the right end, the same way.
@ $B92E ssub=ADD A,screen_buffer%$100+$60
  $B93A Clear the pixel.
  $B93D Are the dots on the way out from the ends?
  $B946 They are on the way back. Move them one pixel closer to the ends. Is this too close?
  $B94B Store the new position, still on the way back.
  $B950
@ $B951 label=dots_move_out
  $B951 Move the dots one pixel further from the ends. Is it time to turn back?
@ $B95B label=dots_turn
  $B95B Turn the dots around. They stay in place for one pass.
  $B963
@ $B964 label=dots_store_pos
  $B964 Keep the new position for the next pass.
  $B968
@ $B969 label=bat_dot_masks
b $B969 Pixel masks of the bat's dots
D $B969 One mask for each pixel position in a byte, from the left.
B $B969,8 Masks
@ $B971 label=bat_dots_pos
g $B971 Position of the dots on the current bat
B $B971,1 Pixels from the bat's ends, 10–34, with bit 7 set on the way back
@ $B972 label=bat_2_controls
g $B972 Controls held for bat 2
B $B972,1 Control bits, as in #R$8ED9
@ $B973 label=kinnock_hidden
b $B973 Kinnock message switch
D $B973 The game starts with 1, and no code that changes it was found.
B $B973,1 0 to show the message, any other value to hide it
@ $B974 label=show_kinnock
c $B974 Show the Kinnock message
D $B974 Shows the #R$B989(message) for about 0.3 seconds if the #R$B973(switch) is 0.
  $B974 Is the message switched off?
  $B979 Print both lines on the black screen.
  $B981 Leave them there for a moment.
  $B986 Turn the screen black again.
@ $B989 label=msg_kinnock
b $B989 Kinnock message
D $B989 Two lines of text in the #R$B4EC(line format).
B $B989,4 Position, attribute and length
B $B98D,19,8,8,3 "KINNOCK COULDNT RUN"
B $B9A0,4 Position, attribute and length
B $B9A4,13,8,5 "A YOUTH CLUB."
@ $B9B1 label=init_program
c $B9B1 Set up the score positions and start values
D $B9B1 Sets the places of the three scores. Every serve starts from the copy of the objects that this routine saves.
N $B9B1 This routine continues into #R$B9E8.
R $B9B1 I:IY value for the ROM interrupt routine
  $B9B1 Keep this value, because the game also uses the register.
  $B9B5 Find the place of the current player's score in the screen buffer.
  $B9BE Find the place of the other player's score.
  $B9C7 Find the place of the high score.
  $B9D0 Start with the first object and its place in the copy.
@ $B9D8 label=save_object
  $B9D8 Copy one object after another. Every serve starts from this copy.
  $B9E0 Clear the draw cost.
@ $B9E8 label=new_game
c $B9E8 Run the menu and set up a new game
D $B9E8 Starts the game that the players choose, in round 1 with no score and three lives. Two players who take turns get three lives each.
N $B9E8 This routine continues into #R$BA4C.
  $B9E8 Put the score and the controls of player 1 first again. A game can end on the turn of player 2, and the place of the score on the screen shows it.
  $B9F2 Let the players choose their game.
  $B9F5 Clear the score.
  $B9FE Clear the digits in both score lines.
  $BA10 Give the current player three lives.
  $BA15 In Double Play the ball changes sides at every serve. This value gives the first serve to bat 1.
@ $BA17 ssub=LD (serve_x+1),A
  $BA1A Player 1 starts, in round 1 with layout 1.
  $BA24 Put back the bricks of the layout.
  $BA27 Give the other player a copy of these bricks.
  $BA32 Give the other player the same lives, bricks left, layout, round and score. The controls stay as they are.
  $BA3D Is this a game for one player?
  $BA43 The other player gets no lives.
@ $BA46 label=new_game_clear
  $BA46 Clear the screen.
@ $BA4C label=start_round
c $BA4C Start a round or a new life
D $BA4C Prepares the playfield for a serve. The round number appears before play begins.
  $BA4C Draw the round's bricks and the rest of the playfield in the screen buffer.
  $BA52 Set up the serve.
  $BA55 Turn the screen black, so that the new pixels stay hidden until the new attributes arrive.
  $BA58 The Kinnock message appears here unless its switch hides it.
  $BA5B Show the playfield.
  $BA61 This call does nothing.
  $BA64 Show the panel with the player and round numbers.
  $BA67 Hold the panel for about a second.
  $BA6C Run the shimmer while the panel stays on the screen.
@ $BA6F keep
N $BA6F The copy that removes the panel loses its last pixel row, because it moves more than 255 bytes (see #R$9CF4). The panel ends above that row, so nothing of it stays on the screen.
  $BA6F Copy the playfield over the panel.
@ $BA78 ssub=LD HL,attr_buffer+$020B
N $BA78 This routine continues into #R$BA83.
@ $BA7B ssub=LD DE,ATTR_BASE+$020B
  $BA78 Put the attributes of the playfield back there too.
@ $BA83 label=main_loop
c $BA83 Main loop
D $BA83 Each turn is one pass of play. The loop ends when a bat catches the Rocket prize, or when no ball or no breakable brick is left.
  $BA83 One value of the second random byte switches a magnet.
  $BA8B Start the count of the balls and bullets in the pass.
  $BA8F Read the controls of bat 1.
  $BA92 Count the pass.
  $BA99 Send in an alien if one is due.
  $BA9C Make new random numbers.
  $BA9F Move bat 1.
  $BAA6 Is this Double Play?
  $BAAD Bat 2 has a gun state of its own, so put that in place.
  $BAB0 Set the controls of bat 1 aside, because bat 2 has its own.
  $BAB4 Read the controls of bat 2.
  $BABA Keep a copy for the balls that bat 2 holds.
  $BAC0 Move bat 2.
  $BAC7 Take the controls of bat 1 back.
  $BACB Keep each bat in its own half of the playfield.
  $BAD9 Take the gun state of bat 1 back.
@ $BADC label=pass_objects
@ $BADC ssub=LD HL,handle_object
  $BADC Give every object except the bats its turn. The bats had theirs.
@ $BAE2 ssub=LD HL,set_object_buf_addr
  $BAE2 Find the new place of every object in the screen buffer.
  $BAE8 Move the shimmer of the hit bricks on by one step.
@ $BAEB label=rocket_check_skip
  $BAEB The serve sets the distance of this jump to 0, so it always leads to the next instruction.
  $BAED Did a bat catch the Rocket prize? This test comes first, so the rocket still flies if the last ball leaves play in the same pass.
@ $BAF4 label=pass_test_end
  $BAF4 Is a ball left?
  $BAFB Is there a brick left to break?
  $BB02 Save what lies behind the objects.
@ $BB05 ssub=LD HL,draw_object
  $BB05 Draw the objects in the screen buffer.
N $BB0B A pass waits here for the next frame interrupt or goes on without it. If a pass takes less than 1/50 second, play runs faster without the wait.
  $BB0B Play the sounds. Skip the wait if a frame interrupt passed in that time or the #R$C101(sound of a brick that does not break) played.
  $BB10 The pass saved one background for each object that it drew. Are there four?
  $BB17 Wait if there are fewer.
  $BB19 With five or more, the draw cost decides. Skip the wait if it is high.
  $BB20 The cost is low, so wait.
@ $BB22 label=pace_four_objects
  $BB22 With four objects, their draw cost does not count. Does bat 1 have its normal width?
  $BB29 Wait if the slot for a prize, a bomb or a 400-point sign is in use.
@ $BB2F label=pace_test_count
  $BB2F Skip the wait if the pass handled fewer than three balls and bullets.
@ $BB36 label=pace_wait
  $BB36 Wait for the next frame interrupt.
@ $BB39 label=pass_draw_dots
  $BB39 Draw the dots on bat 1.
  $BB40 Is this Double Play?
  $BB47 Draw the dots on bat 2, which have a position of their own.
@ $BB54 label=pass_show_objects
@ $BB54 ssub=LD HL,show_object
  $BB54 Copy the area around every object to the screen.
  $BB5A Did a brick break?
  $BB5E Show the gaps that the broken bricks left.
  $BB61 Show a changed magnet, and take the objects out of the screen buffer again.
  $BB64 Stop here if a pause key is down.
  $BB67 Start the next pass.
@ $BB6A label=fly_rocket
c $BB6A Carry the bat away with the rocket
D $BB6A Removes every object except the rocket and the bat that caught the Rocket prize. It runs until the rocket leaves the screen.
N $BB6A #UDGTABLE { #HTML(<img src="../images/clips/rocket-launch.png" alt="Rocket flight" />) } TABLE#
  $BB6A Start at the first object.
@ $BB73 label=rocket_hide_object
  $BB73 Is the slot in use?
  $BB79 Mark the object for removal.
@ $BB7D label=rocket_hide_next
  $BB7D Repeat for the next object.
  $BB81 Put the bat that caught the prize back in play. #R$AA9D sets the operand to its address.
@ $BB83 label=rocket_bat
  $BB87 Put the rocket back in play too.
  $BB8C Queue the sound of the rocket in the first slot, in place of any sound there.
  $BB91 Start the count of passes that times the flight.
  $BB95 The launch pass already moved the rocket, so the first turn only draws it.
@ $BB97 label=rocket_pass
  $BB97 Count the pass.
  $BB9E Make new random numbers.
@ $BBA1 ssub=LD HL,handle_object
  $BBA1 Move the rocket, which takes the bat along.
  $BBA7 Move the shimmer of the hit bricks on by one step.
@ $BBAA label=rocket_draw
@ $BBAA ssub=LD HL,set_object_buf_addr
  $BBAA Draw the rocket and the bat in the screen buffer.
@ $BBB3 ssub=LD HL,draw_object
  $BBB9 Wait for the next frame interrupt in every pass. Meanwhile, #REGiy holds the #R$B793(value for the ROM interrupt routine).
  $BBC0 Play the sound.
@ $BBC3 ssub=LD HL,show_object
  $BBC3 Copy the area around every object to the screen. The first turn also wipes off the objects that the launch removed.
  $BBC9 Did a brick break in the last pass of play?
  $BBCD Show the gaps that the broken bricks left.
  $BBD0 Take the objects out of the screen buffer again.
  $BBD3 Stop here if a pause key is down.
  $BBD6 Is the rocket off the screen?
  $BBDD Fly on.
@ $BBE0 label=advance_round
c $BBE0 Advance the round number and the layout
D $BBE0 Selects the next layout with all its bricks. Layout 1 follows the last one.
  $BBE0 Count the round.
  $BBE7 Is there a next layout?
  $BBEF Select it.
@ $BBF4 label=advance_to_layout_1
  $BBF4 Start again with layout 1.
@ $BBF8 label=advance_round_refill
  $BBF8 Put the bricks back and count them.
@ $BBFB label=end_rocket_round
c $BBFB End a round finished by the rocket
D $BBFB Scores the breakable bricks that are still in place.
N $BBFB This routine continues into #R$BBFE.
  $BBFB
@ $BBFE label=go_to_next_round
c $BBFE Go to the next round
  $BBFE Is every breakable brick broken?
  $BC02 Show the final score, and play one more step of the sounds.
  $BC05 Move on to the next round, and start it after a pause.
@ $BC10 label=end_play
c $BC10 End play in a round
D $BC10 Removes the objects from the playfield. A last ball that leaves play in the pass that breaks the last breakable brick costs no life.
  $BC10 Is there a changed magnet that the screen does not show yet?
  $BC16 Copy the magnet to the screen, as #R$987A does.
  $BC2C Forget the change, now that the screen shows it.
@ $BC30 label=end_remove_objects
  $BC30 Start at the first object.
  $BC39 Set the value of the rocket's slot aside, although that slot is always empty here.
@ $BC3D label=end_mark_object
  $BC3D Is the slot in use?
  $BC43 Mark the object for removal.
@ $BC47 label=end_mark_next
  $BC47 Repeat for the next object.
  $BC4B Put the value of the rocket's slot back.
@ $BC4F ssub=LD HL,draw_object
  $BC4F This draws nothing, because every object carries the mark for removal.
@ $BC55 ssub=LD HL,show_object
  $BC55 Copy the clean playfield over every object.
  $BC5B Did a brick break in the last pass?
  $BC5F Show the gaps that the broken bricks left.
N $BC62 This routine continues into #R$BC69 if a breakable brick is left.
  $BC62 With no breakable brick left, the round is over.
@ $BC69 label=lose_life
c $BC69 Burst the bat and take a life
D $BC69 Sparks fly from the bat, or from both bats in Double Play. If two players take turns, the other player continues, unless that player has no lives left.
N $BC69 #UDGTABLE { #HTML(<img src="../images/clips/sparks.png" alt="Lost life" />) } TABLE#
  $BC69 Queue the sound of a lost life in the first slot, in place of any sound there.
@ $BC70 ssub=LD (sfx_queue+1),A
  $BC73 Allow an Extra life prize again in the next life.
  $BC77 Start at the first slot. Every slot except the rocket's gets a spark.
@ $BC85 ssub=LD (sparks_bat_offset+1),A
  $BC7D Store the distance from bat 1 to bat 2 for later.
  $BC88 The first spark starts to the left of the middle of bat 1, so that the row of ten straddles it.
  $BC91 It flies to the left and a little down.
@ $BC96 label=spark_start
  $BC96 Start the countdown to the next frame of the spark.
  $BC9E Set the contact size and the sprite size.
  $BCAE It has no last place on the screen. It starts with the first frame.
  $BCB4 Turn the object into a spark at the height of the bat.
  $BCBF Set the heading and the speed.
  $BCC6 Turn the next heading clockwise. The ten sparks fan out from the left over the top to the right.
  $BCCC Start the next spark three pixels further right.
  $BCD3 Is this Double Play?
  $BCDA Start with the second spark, the first one that flies from bat 2.
@ $BCE3 label=spark_move_to_bat_2
  $BCE3 Move the spark over by the distance between the bats.
@ $BCE6 label=sparks_bat_offset
  $BCEB Step over the spark that stays with bat 1.
@ $BCF1 label=sparks_pass
N $BCF1 This loop never waits for the frame interrupt, so more and larger sparks slow it down.
  $BCF1 Make new random numbers.
@ $BCF4 ssub=LD HL,handle_object
  $BCF4 Move the sparks.
  $BCFA Move the shimmer of the hit bricks on by one step.
@ $BCFD ssub=LD HL,set_object_buf_addr
  $BCFD Find the sparks in the screen buffer.
  $BD03 Save what lies behind the sparks.
@ $BD06 ssub=LD HL,draw_object
  $BD06 Draw the sparks unless the second one is at its end. That spark moves only to the left and right, so it never falls out of the playfield. No other spark outlasts it.
  $BD10 Play the sound.
@ $BD13 ssub=LD HL,show_object
  $BD13 Copy the area around every spark to the screen.
  $BD19 This test never finds a broken brick, because #R$BC10 already showed the gaps.
  $BD20 Take the sparks out of the screen buffer again.
  $BD23 Stop here if a pause key is down.
  $BD26 Go on until the slot of the second spark is empty.
  $BD2D Pause for about a second.
  $BD32 Take a life.
  $BD39 Was it the last one?
  $BD3B Do two players take turns?
  $BD3F Then let the other one play.
  $BD42 Start the next life.
@ $BD45 label=game_over
c $BD45 Show the game-over message
D $BD45 The score can earn a place in the high-score table. Play goes on with the other player if that player has lives left.
  $BD45 Leave the playfield in view for a moment.
  $BD4A Clear the screen.
  $BD50 Put the number of the player in the message.
  $BD57 Show the message.
  $BD5F Is this Double Play?
  $BD64 The line for both players covers the one with the player number.
  $BD67 Leave the message in view for a few seconds.
  $BD6C Take the score as the high score if it is high enough. If it earns a place in the table, the player enters a name.
  $BD72 Is this Double Play?
  $BD79 Do the same for the score of player 2. The first swap changes the player number, because the lives that player 2 got at the start of the game are still there.
  $BD85 Go back to the menu.
@ $BD88 label=game_over_two_players
  $BD88 A single player goes back to the menu.
  $BD8C Does the other player have lives left?
  $BD93 Let the other player go on.
@ $BD99 label=msg_game_over
g $BD99 Game-over message
D $BD99 Two lines of text in the #R$B4EC(line format).
B $BD99,4 Position, attribute and length
B $BD9D,9,8,1 "GAME OVER"
B $BDA6,4 Position, attribute and length
B $BDAA,8 "PLAYER"
@ $BDB2 label=msg_game_over_player
B $BDB2,1 Player number, 1 or 2
@ $BDB3 label=print_both_players
c $BDB3 Print the game-over line of Double Play
  $BDB3 Print the line that names both players.
@ $BDB9 label=msg_both_players
b $BDB9 Message for both players
D $BDB9 A line of text for Double Play in the #R$B4EC(line format).
B $BDB9,4 Position, attribute and length
B $BDBD,15,8,7 "PLAYERS 1 AND 2"
@ $BDCC label=unused_bdcc
u $BDCC Unused bytes
B $BDCC,3
@ $BDCF label=copy_buffer_to_screen
@ $BDCF ssub=LD DE,SCREEN_BASE
c $BDCF Copy the screen buffer to the screen
D $BDCF Copies the pixels only.
  $BDCF Start at the top pixel row of the screen. The buffer holds the pixel rows in order.
@ $BDD9 label=buffer_row_copy
  $BDD9 Copy one pixel row.
  $BDE0 Move down one pixel row on the screen. Is it in the same character row?
  $BDE7 Move down one character row. Does it start the next third of the screen?
  $BDED Return to the top pixel row of the character.
@ $BDF1 label=buffer_row_next
  $BDF1 Repeat for the next pixel row.
  $BDF5
@ $BDF6 label=copy_attrs_to_screen
@ $BDF6 ssub=LD DE,ATTR_BASE
c $BDF6 Copy the attribute buffer to the screen
  $BDF6 Copy the attribute of every character cell.
  $BE01
@ $BE02 label=swap_bytes
c $BE02 Swap two runs of bytes
R $BE02 I:HL address of one run
R $BE02 I:DE address of the other run
R $BE02 I:B length of each run in bytes
  $BE02 Swap the runs byte by byte.
  $BE0B
@ $BE0C label=change_player
c $BE0C Change to the other player
D $BE0C Swaps the brick layouts, the scores and the lives. It does nothing if the other player has no lives left.
  $BE0C Does the other player have a life left?
  $BE11 Find the bricks of the current player and the layout of the other one.
  $BE1D Start at the first of the other player's bricks.
@ $BE22 label=swap_brick
  $BE22 Put one byte of the #R$6100(other player's bricks) into that player's layout. The byte of the current player takes its place. The two layouts can be the same one.
N $BE29 This routine continues into #R$BE30.
  $BE29 Repeat for the next place.
@ $BE30 label=swap_player_data
c $BE30 Swap the scores and lives of the players
D $BE30 Swaps the round, the layout number and the controls as well, and the places of the two scores on the screen. It also changes the player number, unless the player who comes in has no lives.
  $BE30 Swap the lives, the bricks left, the layout, the round, the score and the controls.
  $BE3B Swap the places of the two scores.
  $BE46 Keep the player number if the player who comes in has no lives.
  $BE4B Change the player number.
  $BE53
@ $BE54 label=refill_and_count
c $BE54 Put back the current layout's bricks and count those to break
  $BE54 Put the bricks back. The count starts from the first one.
  $BE5C Start the count.
@ $BE60 label=count_brick
  $BE60 Neither a gap nor an unbreakable brick counts.
  $BE65 One more brick to break.
@ $BE66 label=count_next
  $BE66 Repeat for the next place.
  $BE69 Set the number of bricks left in the round.
  $BE6D
@ $BE6E label=update_high_score
c $BE6E Update the high score
D $BE6E Copies the current player's score to the high score if it is higher.
  $BE6E Start with the first two digits of both scores.
@ $BE76 label=compare_score_digits
  $BE76 Is the high score higher? Then it stays.
  $BE79 Is the player's score higher?
  $BE7B These digits are equal, so compare the next two. Two equal scores reach the copy, which then changes nothing.
@ $BE7F label=copy_high_score
  $BE7F Copy the score.
  $BE8A
@ $BE8B label=draw_playfield
c $BE8B Draw the playfield in the screen buffer
D $BE8B Draws the background, the border, the lives, the scores, the magnets and the bricks.
N $BE8B #UDGTABLE { =h Game for one player | =h Double Play } { #HTML(<img src="../images/clips/playfield.png" alt="Game for one player" />) | #HTML(<img src="../images/clips/playfield-double-play.png" alt="Double Play" />) } TABLE#
  $BE8B Find the background tile of the layout. The four tiles repeat every four layouts.
@ $BE9A ssub=LD (playfield_background+1),DE
  $BE97 Keep the tile in the operand of the loop below.
  $BE9E Start at the top left. The Y position of a picture is that of its lowest pixel row.
@ $BEA1 label=playfield_background
  $BEA1 Draw one tile and its attributes.
  $BEAA Go one tile to the right. Is the edge of the screen still ahead?
  $BEB0 Go back to the left edge, one tile further down. Is the screen full?
@ $BEBA keep
  $BEBA The sides of the border are bars and pipes in turn. One register set holds the lowest pipe.
@ $BEC1 keep
  $BEC1 The other set holds the lowest bar, which comes first. The pieces of each side go from the bottom up.
@ $BEC9 label=draw_side_pieces
  $BEC9 Draw the piece on the left side.
  $BED3 Draw the piece on the right side. Its picture follows that of the left piece.
  $BEDB Go up 56 pixel rows, the height of one bar and one pipe. The next piece of this kind goes there.
  $BEE0 Switch to the other kind of piece. The stack carries the count from one register set to the other.
@ $BEE4 ssub=LD HL,screen_buffer-$BF
  $BEE4 Start beside the top bar. It starts above the screen, so the lowest addresses here are in the attribute buffer.
@ $BEED label=draw_bar_lines
  $BEED Start with the bar on the left side. The line leaves out the two pixel rows at each end of the bar.
@ $BEF1 label=draw_left_bar_line
  $BEF1 Draw a black line on the first pixel column of the playfield.
  $BEF6 Go across to the bar on the right side.
@ $BEFE label=draw_right_bar_line
  $BEFE Draw a black line on the last pixel column of the playfield.
  $BF03 Go down to the next bar, 56 pixel rows below.
  $BF0B The first line on the right also changed the ink of some cells in the attribute buffer, if the number of that ink is odd.
@ $BF10 ssub=LD HL,attr_buffer+$025E
@ $BF13 ssub=LD A,(attr_buffer+$025D)
  $BF10 The cell to their left still has the attribute of the background.
@ $BF16 label=repair_tile_color
  $BF16 Put the attribute back in these cells.
  $BF1A Start with the leftmost piece of the top border.
@ $BF21 label=draw_top_piece
  $BF21 Take the next picture from the list.
  $BF29 Draw the picture and its attributes.
  $BF2F Go right by the width of a piece, until the position passes the edge of the screen.
@ $BF35 ssub=LD HL,screen_buffer+$0101
  $BF35 Start at the left end of the first pixel row of the playfield.
@ $BF3D label=draw_top_line
  $BF3D Draw a black line with gaps under the pipes. Each mask names the pixels to clear in one character column.
  $BF44 Start the row of lives at the left.
  $BF49 The row leaves out the life in play. Is there another one?
  $BF4F Set the count of sprites, one for each life that is not in play.
@ $BF54 label=draw_life
  $BF54 Draw the sprite at the present place.
  $BF5B Go one place to the right. Does the row have room for it?
  $BF64 Keep the new place for the next life.
@ $BF67 label=next_life
  $BF67 Repeat for the next life. When the row is full, the others all go on its last place.
@ $BF6A label=draw_divider
  $BF6A Is this Double Play?
  $BF71 Draw the divider between the two halves.
@ $BF7B label=draw_score_titles
  $BF7B Draw the "1UP" title over the left score.
  $BF8D Draw the "2UP" title over the right score.
  $BF9A Draw the high-score title in the middle.
  $BFA7 Draw the score of the current player.
  $BFB1 Draw the score of the other player.
  $BFBB Draw the high score.
  $BFC5 Draw the magnets and the bricks. The shadow comes last, so it also falls on the left half of the bricks at the left side.
  $BFCE
@ $BFCF label=draw_border_shadow
@ $BFCF ssub=LD HL,attr_buffer+$21
c $BFCF Draw the shadow of the border
D $BFCF Darkens the character column at the left side of the playfield and the character row at its top.
  $BFCF Start at the top left cell of the playfield.
@ $BFD7 label=shade_left_side
  $BFD7 Shade the cells from the top down.
@ $BFDC ssub=LD HL,attr_buffer+$22
  $BFDC Start at the second cell of the top. The first is already dark.
@ $BFE1 label=shade_top_side
  $BFE1 Shade the cells from left to right.
  $BFE6
@ $BFE7 label=border_top_pieces
w $BFE7 Pieces of the top border
D $BFE7 Addresses of the pictures that make the top border, from left to right.
@ $BFF7 label=border_top_masks
b $BFF7 Pixel masks for the line under the top border
D $BFF7 One byte per character column across the playfield. A clear bit clears the pixel.
B $BFF7,30,8,8,8,6 Masks
@ $C015 label=pic_background_1
b $C015 Background tile 1
N $C015 #UDGTABLE { #UDGARRAY2,,3,2,flip=2($C017-$C028-1-16)[$C039-$C03C](pic_background_1) } TABLE#
N $C015 #UDGTABLE { #HTML(<img src="../images/clips/ground-1.png" alt="Background 1" />) } TABLE#
B $C015,2 Width in bytes and height in pixel rows
B $C017,32,2 Pixels, from the bottom row up
B $C037,2 Width and height in character cells
B $C039,4,2 Attributes, from the bottom row up
@ $C03D label=get_buffer_addr
c $C03D Find a pixel position in the screen buffer
R $C03D I:L X position in pixels
R $C03D I:H Y position in pixels
R $C03D O:HL address in the screen buffer
  $C03D Address = start of the buffer + Y × 32 + X ÷ 8, with the quotient rounded down.
@ $C04D ssub=LD B,screen_buffer/$100
  $C050
@ $C051 label=get_attr_buffer_addr
c $C051 Find a pixel position in the attribute buffer
R $C051 I:L X position in pixels
R $C051 I:H Y position in pixels
R $C051 O:HL address in the attribute buffer
  $C051 Address = start of the buffer + (Y ÷ 8) × 32 + X ÷ 8, with both quotients rounded down.
@ $C060 ssub=LD B,attr_buffer/$100
  $C063
@ $C064 label=find_free_sfx_slot
c $C064 Find a free sound slot
D $C064 Looks at the first four slots and settles for the fifth if they are all busy. The new sound then replaces any sound in the fifth slot.
R $C064 O:IX address of the slot to fill
  $C064 Start at the first slot.
@ $C06D label=find_free_sfx_slot_loop
  $C06D Is this slot free?
  $C072 Try the next slot.
  $C076
@ $C077 label=play_sfx_queue
c $C077 Play one step of every queued sound
D $C077 Also redraws the scores if they need it.
R $C077 O:F zero flag set if no frame interrupt passed and no #R$C101(sound of a brick that does not break) played
R $C077 O:IY value for the ROM interrupt routine
  $C077 Set #REGiy for the ROM interrupt routine.
  $C07B Remember the frame counter, so that a change shows at the end.
  $C081 Let the frame interrupts run while the sounds play.
  $C084 Does a score need a redraw?
  $C08B Start at the first slot.
@ $C091 label=play_sfx_queue_loop
  $C091 Play one step of the sound in this slot, if it holds one.
  $C099 Go on to the next slot.
  $C0A1 Did the frame counter change?
  $C0A9
@ $C0AB label=run_sfx
@ $C0AB ssub=LD HL,sfx_handlers-2
c $C0AB Play one step of a sound effect
D $C0AB The routine of the effect frees the slot at the last step, if the sound has one.
R $C0AB I:A number of the sound effect, from 1
R $C0AB I:IX address of its sound slot
  $C0AB Look up the routine of the effect. The numbers start at 1, so the base lies one entry before the list.
  $C0B7 The routine returns to the caller.
@ $C0B8 label=sfx_queue
g $C0B8 Sound queue
D $C0B8 Five slots of 7 bytes.
D $C0B8 #TABLE(default) { =h Offset | =h Content } { 0 | Effect number, 0 if the slot is free } { 1 | Step counter, or length of half a cycle } { 2 | Length of half a cycle of the rocket sound } { 3–6 | Unused } TABLE#
B $C0B8,7 First slot, also for the shimmer, the rocket and the lost life
B $C0BF,7 Second slot
B $C0C6,7 Third slot
@ $C0CD label=sfx_slot_4
B $C0CD,7 Fourth slot, also for the killed alien
@ $C0D4 label=sfx_slot_5
B $C0D4,7 Fifth slot, also for the brick that does not break
@ $C0DB label=sfx_handlers
w $C0DB Sound effect routines
D $C0DB Addresses of the routines in the order of the effect numbers, which start at 1.
@ $C0F3 label=sfx_brick_break
c $C0F3 Sound of a broken brick
D $C0F3 Plays when a ball breaks a brick.
N $C0F3 #HTML(#SERVE#POKES$C0B8,1#LEADIN($BB36)#AUDIO(sim=1,start=$6200,stop=$C100,cmio=1,vol=25)(sfx_brick_break.wav)#POPS)
R $C0F3 I:IX address of the sound slot
  $C0F3 Play the whole sound in one pass.
  $C0F9 This has no effect, because the sound has only one step.
  $C0FC Free the slot.
  $C100
@ $C101 label=sfx_brick_hit
c $C101 Sound of a brick that does not break
D $C101 Plays when a ball or a bullet hits a brick and leaves it in place, and once in the shimmer before a serve.
N $C101 #HTML(#SERVE#POKES$C0D4,2#LEADIN($BB36)#AUDIO(sim=1,start=$6200,stop=$C115,cmio=1,vol=25)(sfx_brick_hit.wav)#POPS)
R $C101 I:IX address of the sound slot
  $C101 Play the whole sound in one pass.
  $C108 Make the frame counter differ from its saved copy. The pass then counts as one in which a frame interrupt passed.
  $C111 Free the slot.
  $C115
@ $C116 label=sfx_ball_release
c $C116 Sound of a ball released from the bat
N $C116 #HTML(#SERVE#POKES$C0B8,4#LEADIN($BB36)#AUDIO(sim=1,start=$6200,stop=$C121,cmio=1,vol=25)(sfx_ball_release.wav)#POPS)
R $C116 I:IX address of the sound slot
  $C116 Play the whole sound in one pass.
  $C11D Free the slot.
  $C121
@ $C122 label=play_burst
c $C122 Play a burst of uneven pulses
R $C122 I:C number of pulses
R $C122 I:E value mixed into each pulse length
  $C122 Mix the number of pulses left with the given value, so that the lengths change from pulse to pulse.
  $C126 The low part gets an even length up to 14, where 0 counts as 256.
  $C129 The high part gets one of four lengths, in steps of 4.
  $C12F Play every pulse.
  $C135
@ $C136 label=play_pulse
c $C136 Play one pulse
R $C136 I:B length of the high part, 0 for 256
R $C136 I:D length of the low part, 0 for 256
  $C136 Drive the speaker high.
@ $C13A label=play_pulse_high
  $C13A Hold it for the high part.
  $C13C Drive the speaker low.
@ $C140 label=play_pulse_low
  $C140 Hold it for the low part.
  $C142
@ $C143 label=sfx_menu_choice
c $C143 Sound of a control choice in the menu
N $C143 #HTML(#PUSHS #LEADIN($94E5)#AUDIO(sim=1,start=$6200,stop=$94F6,vol=25)(sfx_menu_choice.wav)#POPS)
N $C143 The sound sets no first length for the high part. The menu leaves 0 there, which counts as 256.
  $C143 Set the number of pulses.
N $C145 This routine continues into #R$C147.
  $C145 Set the first length of the low part.
@ $C147 label=play_pulse_run
c $C147 Play pulses with a new length each time
R $C147 I:C length of the first high part, 0 for 256
R $C147 I:D length of the first low part, 0 for 256
R $C147 I:E number of pulses
  $C147 Play a pulse.
  $C14B Lengthen both parts for the next pulse. After a length of 256 comes 1.
  $C150
@ $C151 label=sfx_magnet
c $C151 Sound of a magnet that switches on or off
N $C151 #HTML(#PUSHS #LEADIN($C151)#AUDIO(sim=1,start=$6200,stop=$C150,vol=25)(sfx_magnet.wav)#POPS)
  $C151 Set the number of pulses and the first length of each part.
  $C157 Play them.
@ $C159 label=sfx_letter_change
c $C159 Sound of a letter change in the name entry
N $C159 #HTML(#PUSHS #LEADIN($C159)#AUDIO(sim=1,start=$6200,stop=$C167,vol=25)(sfx_letter_change.wav)#POPS)
  $C159 The number of pulses also serves as the first length of the high part.
@ $C15E label=sfx_letter_change_loop
  $C15E Play a pulse.
  $C162 Shorten the low part and lengthen the high part for the next pulse. Both lengths wrap past 0 on the way.
  $C167
@ $C168 label=sfx_letter_enter
c $C168 Sound of a letter entered in the name entry
N $C168 #HTML(#PUSHS #LEADIN($C168)#AUDIO(sim=1,start=$6200,stop=$C135,vol=25)(sfx_letter_enter.wav)#POPS)
  $C168 Play a long burst.
@ $C16F label=sfx_bounce
c $C16F Sound of a ball that bounces off a wall or a bat
N $C16F #HTML(#SERVE#POKES$C0B8,3#LEADIN($BB36)#AUDIO(sim=1,start=$6200,stop=$C179,cmio=1,vol=25)(sfx_bounce.wav)#POPS)
R $C16F I:IX address of the sound slot
  $C16F Play the whole sound in one pass.
  $C175 Free the slot.
  $C179
@ $C17A label=sfx_rocket
c $C17A Sound of the rocket
D $C17A Plays while the rocket carries the bat away and while the game adds the points of the bricks left. It has no last step.
N $C17A #HTML(#SERVE#SIM(start=$AA9D,stop=$AAD1,iy=$9B54)#POKES$8D46,$38#LEADIN($BB36)#AUDIO(sim=1,start=$6200,stop=$BC05,cmio=1,vol=25)(sfx_rocket.wav)#POPS)
R $C17A I:IX address of the sound slot
  $C17A Play one cycle.
  $C182 Move on to the next step.
  $C18B
@ $C18C label=sfx_unused
c $C18C Unused sound effect
N $C18C #HTML(#PUSHS #LEADIN($C18C)#AUDIO(sim=1,start=$6200,stop=$C1A7,vol=25)(sfx_unused.wav)#POPS)
  $C18C Set the number of sweeps and the step of the first one.
@ $C190 label=sfx_unused_sweep
  $C190 Start each sweep from the same length.
@ $C194 label=sfx_unused_cycle
  $C194 Play one cycle.
  $C199 Shorten the next cycle by the step until the length passes 0.
  $C19E Take a larger step in the next sweep.
  $C1A2 Play every sweep.
  $C1A6 Switch interrupts off.
  $C1A7
@ $C1A8 label=sfx_alien_killed
c $C1A8 Sound of a killed alien
D $C1A8 Lasts 22 passes, in two runs of steps.
N $C1A8 #HTML(#SERVE#POKES$C0CD,6;$C0CE,$30#LEADIN($BB36)#AUDIO(sim=1,start=$6200,stop=$C1CE,cmio=1,vol=25)(sfx_alien_killed.wav)#POPS)
R $C1A8 I:IX address of the sound slot
  $C1A8 Play one cycle, with a random length added to that of the step.
N $C1B6 The first run has even counts and the second has odd ones, so each run meets only its own limit.
  $C1B6 Move on to the next step. Is the second run over?
  $C1C2 Is the first run over?
  $C1C5 Start the second run.
  $C1C9
@ $C1CA label=sfx_alien_killed_end
  $C1CA Free the slot.
  $C1CE
@ $C1CF label=sfx_extra_life
c $C1CF Sound of an extra life
D $C1CF Lasts 16 passes and sounds in every second one.
N $C1CF #HTML(#SERVE#POKES$C0B8,7;$C0B9,$20#LEADIN($BB36)#AUDIO(sim=1,start=$6200,stop=$C1EC,cmio=1,vol=25)(sfx_extra_life.wav)#POPS)
R $C1CF I:IX address of the sound slot
  $C1CF Does this step stay silent?
  $C1D6 The step counter sets the length of the cycles.
@ $C1E1 label=sfx_extra_life_count
  $C1E1 Move on to the next step. Was this the last one?
  $C1E8 Free the slot.
  $C1EC
@ $C1ED label=sfx_life_lost
c $C1ED Sound of a lost life
D $C1ED Plays while the sparks fly from the bat. It has no last step.
N $C1ED #HTML(#SERVE#LEADIN($BC10)#AUDIO(sim=1,start=$6200,stop=$BD2D,cmio=1,vol=25)(sfx_life_lost.wav)#POPS)
R $C1ED I:IX address of the sound slot
  $C1ED The first length is a quarter of the step counter plus a constant, so it changes only at every fourth step.
  $C1F7 Play two cycles.
  $C1FC Move on to the next step.
  $C1FF
@ $C200 label=sfx_bat_grow
c $C200 Sound of the bat as it grows
D $C200 Lasts 17 passes. It waits in silence while the gun of bat 1 opens or closes.
N $C200 #HTML(#SERVE#POKES$C0B8,9;$C0B9,$C0#LEADIN($BB36)#AUDIO(sim=1,start=$6200,stop=$C21C,cmio=1,vol=25)(sfx_bat_grow.wav)#POPS)
R $C200 I:IX address of the sound slot
  $C200 Does bat 1 have a gun change due or under way?
  $C205 Play one cycle per pass.
  $C20D Move on to the next step. Was this the last one?
  $C218 Free the slot.
  $C21C
@ $C21D label=sfx_bat_shrink
c $C21D Sound of the bat as it shrinks
D $C21D Lasts 17 passes.
N $C21D #HTML(#SERVE#POKES$C0B8,10;$C0B9,$10#LEADIN($BB36)#AUDIO(sim=1,start=$6200,stop=$C234,cmio=1,vol=25)(sfx_bat_shrink.wav)#POPS)
R $C21D I:IX address of the sound slot
  $C21D Play one cycle per pass.
  $C225 Move on to the next step. Was this the last one?
  $C230 Free the slot.
  $C234
@ $C235 label=sfx_bullet
c $C235 Sound of a fired bullet
N $C235 #HTML(#SERVE#POKES$C0B8,11#LEADIN($BB36)#AUDIO(sim=1,start=$6200,stop=$C240,cmio=1,vol=25)(sfx_bullet.wav)#POPS)
R $C235 I:IX address of the sound slot
  $C235 Play the whole sound in one pass.
  $C23C Free the slot.
  $C240
@ $C241 label=sfx_prize
c $C241 Sound of a caught prize
D $C241 Plays for every prize except Extra life, which has a #R$C1CF(sound of its own). The #R$C17A(sound of the rocket) or the #R$C1ED(sound of a lost life) can replace it.
N $C241 #HTML(#SERVE#POKES$C0B8,12#LEADIN($BB36)#AUDIO(sim=1,start=$6200,stop=$C24C,cmio=1,vol=25)(sfx_prize.wav)#POPS)
R $C241 I:IX address of the sound slot
  $C241 Play the whole sound in one pass.
  $C248 Free the slot.
  $C24C
@ $C24D label=play_cycle
c $C24D Play one cycle of a square wave
N $C24D Each half lasts 13 T-states per unit of its length, plus a small constant. A frame interrupt inside the cycle stretches one half.
R $C24D I:E length of each half of the cycle, 0 for 256
  $C24D Let the frame interrupts run.
  $C24F Drive the speaker high.
@ $C253 label=play_cycle_high
  $C253 Hold it for the first half.
  $C255 Drive the speaker low.
@ $C259 label=play_cycle_low
  $C259 Hold it for the second half.
  $C25B
@ $C25C label=play_tone
c $C25C Play a steady tone
R $C25C I:D number of cycles
R $C25C I:E length of each half of a cycle, 0 for 256
  $C25C Play every cycle at the same length.
  $C262
@ $C263 label=play_tone_sweep
c $C263 Play a tone with a new length for every cycle
R $C263 I:D number of cycles
R $C263 I:E length of each half of the first cycle, 0 for 256
  $C263 Hold the present length for one cycle.
  $C266 Shorten the next cycle by 8. A length of 0 counts as 256, so the lengths start again from the long end.
  $C26A Play every cycle.
  $C26D
@ $C26E label=unused_c26e
u $C26E Unused bytes
B $C26E,6
i $C274
