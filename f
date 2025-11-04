bool inline bit_n_is_zero_in_byte(char b, int n)
{
    char bit_checker = 0x0;
    bool ret = false;

    if (n > 7 || n < 0)
    {
        printf("bit_n_is_zero_in_byte receive n from 0 to 7 only\n");
        return false;
    }

    bit_checker = 0x1 << n;
    ret = ((b & bit_checker) == 0x0 ? true: false);
    //printf("bit %d is zero ? %s \n", n, ret? "true": "false");
    return ret;
}

int find_slice_frame_type(char *data, int length)
{
    int ret = -1;
    int cur_byte_index = 0;
    int cur_byte_bit_index = 7; // from left to right binary
    int zero_count = 0;
    bool cur_bit_is_zero = false;

    if (data == nullptr)
    {
        printf("data pointer for find_slice_frame_type is null\n");
        return ret;
    }

    if (length <= 0)
    {
        printf("data size for find_slice_frame_type is not big than 0\n");
        return ret;
    }

    printf("output bit of 2 bytes\n");
    if (length >= 2 && false)
        std::cout << std::bitset<16>((short)(*data)) << std::endl;
    // first_mb_in_slice part
    while(1)
    {
        cur_bit_is_zero = bit_n_is_zero_in_byte(data[cur_byte_index], cur_byte_bit_index);
        if (cur_bit_is_zero == true)
        {
            zero_count = zero_count + 1;
            if (cur_byte_bit_index == 0)
            {
                printf("byte %d has been all consumed\n", cur_byte_index);
                cur_byte_index = cur_byte_index + 1;
                cur_byte_bit_index = 7;
                if (cur_byte_index >= length)
                {
                    printf("input data length is too short to contain complete first_mb_in_slice prefix\n");
                    return -1;
                }
                continue;
            }
            cur_byte_bit_index = cur_byte_bit_index - 1;
            continue;
        }
        else
        {
            int bytes_used = 0;
            int bit_remaining = 0;
            printf("finish first_mb_in_slice prefix part\n");
            printf("first_mb_in_slice prefix has %d zero, that means suffix has %d bit afterward, and", zero_count, zero_count+1);
            printf("cur byte index is %d, cur bit index is %d\n", cur_byte_index, cur_byte_bit_index);

            // suffix
            bytes_used = (zero_count + 1)/8;
            bit_remaining = (zero_count + 1)%8;

            if (cur_byte_index + bytes_used >= length)
            {
                printf("input data length is too short to contain complete first_mb_in_slice prefix+suffix\n");
                return -1;
            }

            // suffix's last bit position
            if (cur_byte_bit_index + 1 < bit_remaining)
            {
                if (cur_byte_index + bytes_used + 1 >= length)
                {
                    printf("input data length is too short to contain complete first_mb_in_slice prefix+suffix\n");
                    return -1;
                }

                cur_byte_index = cur_byte_index + bytes_used + 1;
                cur_byte_bit_index = 7 - (bit_remaining - cur_byte_bit_index - 1 - 1);

                //slice type seg start index
                if (cur_byte_bit_index != 0)
                {
                    cur_byte_bit_index = cur_byte_bit_index - 1;
                }
                else
                {
                    cur_byte_index = cur_byte_index + 1;
                    if (cur_byte_index >= length)
                    {
                        printf("input data length is too short to contain slice type part\n");
                        return -1;
                    }
                    cur_byte_bit_index = 7;
                }
                
            }
            else
            {
                cur_byte_index = cur_byte_index + bytes_used;
                cur_byte_bit_index = cur_byte_bit_index - (bit_remaining - 1);

                if (cur_byte_bit_index != 0)
                {
                    cur_byte_bit_index = cur_byte_bit_index -1;
                }
                else
                {
                    cur_byte_index = cur_byte_index + 1;
                    if (cur_byte_index >= length)
                    {
                        printf("input data length is too short to contain slice type part\n");
                        return -1;
                    }
                    cur_byte_bit_index = 7;
                }
                
            }

            break;
        }
    }

    zero_count = 0;
    // slice type part
    while(1)
    {
        printf("going to slice type part, byte index is %d, bit index is %d\n", cur_byte_index, cur_byte_bit_index);
        cur_bit_is_zero = bit_n_is_zero_in_byte(data[cur_byte_index], cur_byte_bit_index);
        if (cur_bit_is_zero == true)
        {
            zero_count = zero_count + 1;
            if (cur_byte_bit_index == 0)
            {
                printf("byte %d has been all consumed\n", cur_byte_index);
                cur_byte_index = cur_byte_index + 1;
                cur_byte_bit_index = 7;
                if (cur_byte_index >= length)
                {
                    printf("input data length is too short to contain complete slice type prefix\n");
                    return -1;
                }
                continue;
            }
            cur_byte_bit_index = cur_byte_bit_index - 1;
            continue;
        }
        else
        {
            int bytes_used = 0;
            int bit_remaining = 0;
            int bit_used = zero_count + 1;
            int j = 0;
            int temp_type = 0;
            char *slice_type_to_string[5] = {
                "P slice",
                "B slice",
                "I slice",
                "SP slice",
                "SI slice"
            };

            printf("finish slice type prefix part\n");
            printf("slice type prefix has %d zero, that means suffix has %d bit afterward\n", zero_count, zero_count+1);
            
            for(j; j < bit_used; j++)
            {
                if (bit_n_is_zero_in_byte(data[cur_byte_index], cur_byte_bit_index) == false)
                {
                    temp_type = temp_type * 2 + 1;
                }
                else
                {
                    temp_type = temp_type * 2 + 0;
                }
            }

            temp_type = temp_type - 1;
            printf("slice type value is %d, name is %s\n", temp_type, slice_type_to_string[temp_type]);

            ret = temp_type;
            
            break;
        }
    }
    return ret;

}

void print_nalu_type(const uint8_t* nalu_data, size_t len, h264_frame_type_t *type) {
    int slice_frame_type = -1; // 0 for P frame, 1 for B frame, 2 for I frame
    if (len < 1) {
        std::cout << "NALU data too short" << std::endl;
        return;
    }
    uint8_t nal_header = nalu_data[0];
    uint8_t nal_type = nal_header & 0x1f;  // 取低5位

    std::cout << "NALU type: " << int(nal_type) << " - ";

    switch (nal_type) {
        case 1: 
        {
            std::cout << "Non-IDR slice (non-keyframe)";
            slice_frame_type = find_slice_frame_type((char*)nalu_data + 1, len - 1);
            if (slice_frame_type == -1)
            {
                printf("unknow frame type for this nalu\n");
            }
            else
            {
                switch (slice_frame_type)
                {
                case 0:
                    *type = H264_P_FRAME;
                    break;
                case 1:
                    *type = H264_B_FRAME;
                    break;
                case 2:
                    *type = H264_I_FRAME;
                    break;
                default:
                    break;
                }
            }

            if (1)
            {
                char data = *((char*)(nalu_data + 1));
                printf("print 2 byte after 1 byte nalu header: ");
                std::cout << std::bitset<8>(data);
                data = *((char*)(nalu_data + 2));
                std::cout << std::bitset<8>(data) << std::endl;
            }
            break;
        }
        case 5:
        { 
            std::cout << "IDR slice (keyframe)";
            slice_frame_type = find_slice_frame_type((char*)nalu_data + 1, len - 1);
            if (slice_frame_type == -1)
            {
                printf("unknow frame type for this nalu\n");
            }
            else
            {
                switch (slice_frame_type)
                {
                case 0:
                    *type = H264_P_FRAME;
                    break;
                case 1:
                    *type = H264_B_FRAME;
                    break;
                case 2:
                    *type = H264_I_FRAME;
                    break;
                default:
                    printf("unknow frame type: %d\n", slice_frame_type);
                    break;
                }
            }

            if (1)
            {
                char data = *((char*)(nalu_data + 1));
                printf("print 2 byte after 1 byte nalu header: ");
                std::cout << std::bitset<8>(data);
                data = *((char*)(nalu_data + 2));
                std::cout << std::bitset<8>(data) << std::endl;
            }
            break;
        }
        case 6: std::cout << "SEI"; *type = H264_SEI_FRAME ;break;
        case 7: std::cout << "SPS"; *type = H264_SPS_FRAME ;break;
        case 8: std::cout << "PPS"; *type = H264_PPS_FRAME ;break;
        case 9: std::cout << "AUD"; *type = H264_AUD_FRAME ;break;
        default: std::cout << "Other type"; break;
    }
    std::cout << std::endl;
}
